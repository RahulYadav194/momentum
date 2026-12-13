import 'dart:developer' as developer;

import '../data/reminder_notification_service.dart';
import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_decision.dart';
import '../domain/reminder_evaluation_target.dart';
import 'reminder_debug_trace.dart';
import 'reminder_evaluation_coordinator.dart';
import 'reminder_evaluation_result.dart';
import 'reminder_notification_delivery_service.dart';
import 'reminder_work_attempts.dart';

enum ReminderBackgroundWorkOutcome {
  succeeded,
  retryableFailure,
  terminalFailure,
}

class ReminderBackgroundWorkResult {
  const ReminderBackgroundWorkResult._({
    required this.outcome,
    this.error,
    this.stackTrace,
  });

  const ReminderBackgroundWorkResult.succeeded()
    : this._(outcome: ReminderBackgroundWorkOutcome.succeeded);

  const ReminderBackgroundWorkResult.retryableFailure({required Object error})
    : this._(
        outcome: ReminderBackgroundWorkOutcome.retryableFailure,
        error: error,
      );

  const ReminderBackgroundWorkResult.terminalFailure({
    required Object error,
    required StackTrace stackTrace,
  }) : this._(
         outcome: ReminderBackgroundWorkOutcome.terminalFailure,
         error: error,
         stackTrace: stackTrace,
       );

  final ReminderBackgroundWorkOutcome outcome;
  final Object? error;
  final StackTrace? stackTrace;
}

class ReminderBackgroundTerminalException implements Exception {
  const ReminderBackgroundTerminalException({
    required this.cause,
    required this.causeStackTrace,
  });

  final Object cause;
  final StackTrace causeStackTrace;

  @override
  String toString() => 'Terminal reminder background failure: $cause';
}

bool mapReminderBackgroundWorkResult(ReminderBackgroundWorkResult result) {
  switch (result.outcome) {
    case ReminderBackgroundWorkOutcome.succeeded:
      return true;
    case ReminderBackgroundWorkOutcome.retryableFailure:
      return false;
    case ReminderBackgroundWorkOutcome.terminalFailure:
      final ReminderBackgroundTerminalException failure =
          ReminderBackgroundTerminalException(
            cause:
                result.error ?? StateError('No failure diagnostic supplied.'),
            causeStackTrace: result.stackTrace ?? StackTrace.current,
          );
      Error.throwWithStackTrace(failure, failure.causeStackTrace);
  }
}

class ReminderBackgroundWorkDependencies {
  const ReminderBackgroundWorkDependencies({
    required this.coordinator,
    required this.attemptStore,
    required this.notificationDeliveryService,
    required this.notificationService,
    required this.clock,
    required this.reconcile,
    required this.close,
  });

  final ReminderEvaluationCoordinator coordinator;
  final ReminderWorkAttemptStore attemptStore;
  final ReminderNotificationDeliveryService notificationDeliveryService;
  final ReminderNotificationService notificationService;
  final ReminderEvaluationClock clock;
  final Future<void> Function(String runningUniqueName) reconcile;
  final Future<void> Function() close;
}

class ReminderBackgroundEvaluationWorker {
  ReminderBackgroundEvaluationWorker({
    required Future<ReminderBackgroundWorkDependencies> Function()
    openDependencies,
  }) : _openDependencies = openDependencies;

  static const String taskName = 'momentum.reminder.evaluate.v1';
  static const int maximumExecutions = 3;

  final Future<ReminderBackgroundWorkDependencies> Function() _openDependencies;

  Future<ReminderBackgroundWorkResult> run(
    Map<String, dynamic>? inputData,
  ) async {
    reminderDebugTrace(
      'worker_entry',
      fields: <String, Object?>{'hasInputData': inputData != null},
    );
    final ReminderWorkAttemptTarget target;
    try {
      target = _targetFromInput(inputData);
    } catch (error, stackTrace) {
      _logFailure('Invalid reminder work input.', error, stackTrace);
      reminderDebugTrace(
        'worker_input_failure',
        fields: <String, Object?>{'errorType': error.runtimeType.toString()},
      );
      return ReminderBackgroundWorkResult.terminalFailure(
        error: error,
        stackTrace: stackTrace,
      );
    }

    reminderDebugTrace(
      'worker_dependencies_start',
      fields: <String, Object?>{
        'localDateKey': target.localDateKey,
        'windowId': target.windowId,
      },
    );
    final ReminderBackgroundWorkDependencies dependencies;
    try {
      dependencies = await _openDependencies();
      reminderDebugTrace(
        'worker_dependencies_ready',
        fields: <String, Object?>{
          'localDateKey': target.localDateKey,
          'windowId': target.windowId,
        },
      );
    } catch (error, stackTrace) {
      _logFailure(
        'Could not initialize background reminder dependencies.',
        error,
        stackTrace,
      );
      reminderDebugTrace(
        'worker_dependencies_failure',
        fields: <String, Object?>{
          'localDateKey': target.localDateKey,
          'windowId': target.windowId,
          'errorType': error.runtimeType.toString(),
        },
      );
      return ReminderBackgroundWorkResult.terminalFailure(
        error: error,
        stackTrace: stackTrace,
      );
    }

    ReminderWorkAttemptReservation? reservation;
    ReminderBackgroundWorkResult result =
        const ReminderBackgroundWorkResult.succeeded();
    try {
      reminderDebugTrace(
        'work_attempt_reservation_start',
        fields: <String, Object?>{
          'localDateKey': target.localDateKey,
          'windowId': target.windowId,
        },
      );
      reservation = await dependencies.attemptStore.reserveExecution(
        target: target,
        nowUtcMs: dependencies.clock.now().toUtc().millisecondsSinceEpoch,
      );
      reminderDebugTrace(
        'work_attempt_reservation_result',
        fields: <String, Object?>{
          'localDateKey': target.localDateKey,
          'windowId': target.windowId,
          'status': reservation.status.name,
          'attemptCount': reservation.attemptCount,
        },
      );
      switch (reservation.status) {
        case ReminderWorkAttemptReservationStatus.staleTarget:
        case ReminderWorkAttemptReservationStatus.expired:
          break;
        case ReminderWorkAttemptReservationStatus.alreadyInProgress:
          final DateTime nowUtc = dependencies.clock.now().toUtc();
          result =
              _canRetry(
                attemptCount: reservation.attemptCount,
                nowUtc: nowUtc,
                expiryUtcMs: target.originalExpiryUtcMs,
              )
              ? ReminderBackgroundWorkResult.retryableFailure(
                  error: StateError(
                    'The matching reminder work attempt is still in progress.',
                  ),
                )
              : ReminderBackgroundWorkResult.terminalFailure(
                  error: StateError(
                    'The in-progress reminder attempt cannot be retried '
                    'within its original execution bounds.',
                  ),
                  stackTrace: StackTrace.current,
                );
          break;
        case ReminderWorkAttemptReservationStatus.exhausted:
          result = ReminderBackgroundWorkResult.terminalFailure(
            error: StateError(
              'The reminder opportunity exhausted its '
              '$maximumExecutions execution budget.',
            ),
            stackTrace: StackTrace.current,
          );
          break;
        case ReminderWorkAttemptReservationStatus.reserved:
          result = await _evaluateReservedAttempt(
            target: target,
            reservation: reservation,
            dependencies: dependencies,
          );
          break;
      }
    } catch (error, stackTrace) {
      _logFailure('Background reminder evaluation failed.', error, stackTrace);
      result = ReminderBackgroundWorkResult.terminalFailure(
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      try {
        reminderDebugTrace(
          'worker_reconciliation_start',
          fields: <String, Object?>{'uniqueName': _uniqueName(target)},
        );
        await dependencies.reconcile(_uniqueName(target));
        reminderDebugTrace(
          'worker_reconciliation_result',
          fields: <String, Object?>{
            'uniqueName': _uniqueName(target),
            'success': true,
          },
        );
      } catch (error, stackTrace) {
        reminderDebugTrace(
          'worker_reconciliation_result',
          fields: <String, Object?>{
            'uniqueName': _uniqueName(target),
            'success': false,
            'errorType': error.runtimeType.toString(),
          },
        );
        _logFailure(
          'Could not reconcile follow-up reminder work.',
          error,
          stackTrace,
        );
        if (result.outcome == ReminderBackgroundWorkOutcome.succeeded) {
          final ReminderWorkAttemptReservation? currentReservation =
              reservation;
          final bool retryable =
              currentReservation != null &&
              currentReservation.status ==
                  ReminderWorkAttemptReservationStatus.reserved &&
              _canRetry(
                attemptCount: currentReservation.attemptCount,
                nowUtc: dependencies.clock.now().toUtc(),
                expiryUtcMs: target.originalExpiryUtcMs,
              );
          result = retryable
              ? ReminderBackgroundWorkResult.retryableFailure(error: error)
              : ReminderBackgroundWorkResult.terminalFailure(
                  error: error,
                  stackTrace: stackTrace,
                );
        }
      }
      if (reservation?.status ==
          ReminderWorkAttemptReservationStatus.reserved) {
        try {
          await dependencies.attemptStore.finishExecution(
            target: target,
            nowUtcMs: dependencies.clock.now().toUtc().millisecondsSinceEpoch,
          );
        } catch (error, stackTrace) {
          _logFailure(
            'Could not finish the durable reminder attempt.',
            error,
            stackTrace,
          );
          result = ReminderBackgroundWorkResult.terminalFailure(
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
      try {
        await dependencies.close();
      } catch (error, stackTrace) {
        _logFailure(
          'Could not close background reminder dependencies.',
          error,
          stackTrace,
        );
        result = ReminderBackgroundWorkResult.terminalFailure(
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    reminderDebugTrace(
      'worker_result',
      fields: <String, Object?>{
        'localDateKey': target.localDateKey,
        'windowId': target.windowId,
        'outcome': result.outcome.name,
        'errorType': result.error?.runtimeType.toString(),
      },
    );
    return result;
  }

  Future<ReminderBackgroundWorkResult> _evaluateReservedAttempt({
    required ReminderWorkAttemptTarget target,
    required ReminderWorkAttemptReservation reservation,
    required ReminderBackgroundWorkDependencies dependencies,
  }) async {
    ReminderBackgroundWorkResult result;
    try {
      reminderDebugTrace(
        'worker_coordinator_evaluation_start',
        fields: <String, Object?>{
          'localDateKey': target.localDateKey,
          'windowId': target.windowId,
        },
      );
      final ReminderEvaluationResult evaluation = await dependencies.coordinator
          .evaluatePass(
            target: ReminderEvaluationTarget(
              localDateKey: target.localDateKey,
              windowId: target.windowId,
              scheduledStartUtcMs: target.scheduledStartUtcMs,
              originalExpiryUtcMs: target.originalExpiryUtcMs,
            ),
          );
      reminderDebugTrace(
        'worker_coordinator_evaluation_result',
        fields: <String, Object?>{
          'localDateKey': evaluation.localDateKey,
          'windowId': target.windowId,
          'outcomes': evaluation.items
              .map((ReminderEvaluationItem item) => item.outcome.name)
              .toList(),
        },
      );
      _logResultErrors(evaluation);
      result = _classify(
        evaluation,
        target: target,
        attemptCount: reservation.attemptCount,
        nowUtc: dependencies.clock.now().toUtc(),
      );
      for (final ReminderEvaluationItem item in evaluation.items) {
        final ReminderCheckInRecord? record = item.record;
        if (record != null &&
            record.state == ReminderCheckInState.ready &&
            record.decisionCode == ReminderDecisionReason.eligible) {
          await dependencies.notificationDeliveryService.deliverPersisted(
            localDateKey: record.localDateKey,
            windowId: record.windowId,
          );
        }
      }
    } catch (error, stackTrace) {
      _logFailure(
        'Reminder evaluation or delivery threw an error.',
        error,
        stackTrace,
      );
      result = ReminderBackgroundWorkResult.terminalFailure(
        error: error,
        stackTrace: stackTrace,
      );
    }

    return result;
  }

  bool _isValidDateKey(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      return false;
    }
    final List<int> parts = value.split('-').map(int.parse).toList();
    final DateTime date = DateTime.utc(parts[0], parts[1], parts[2]);
    return date.year == parts[0] &&
        date.month == parts[1] &&
        date.day == parts[2];
  }

  ReminderWorkAttemptTarget _targetFromInput(Map<String, dynamic>? inputData) {
    final Object? localDateKey = inputData?['localDateKey'];
    final Object? windowId = inputData?['windowId'];
    final Object? scheduledStartUtcMs = inputData?['scheduledStartUtcMs'];
    final Object? originalExpiryUtcMs = inputData?['originalExpiryUtcMs'];
    if (localDateKey is! String || !_isValidDateKey(localDateKey)) {
      throw const FormatException('Reminder work has an invalid local date.');
    }
    if (windowId is! String) {
      throw const FormatException('Reminder work has no check-in window ID.');
    }
    if (scheduledStartUtcMs is! int || originalExpiryUtcMs is! int) {
      throw const FormatException(
        'Reminder work has no immutable start and expiry.',
      );
    }
    final ReminderEvaluationTarget validated = ReminderEvaluationTarget(
      localDateKey: localDateKey,
      windowId: windowId,
      scheduledStartUtcMs: scheduledStartUtcMs,
      originalExpiryUtcMs: originalExpiryUtcMs,
    );
    return ReminderWorkAttemptTarget(
      localDateKey: validated.localDateKey,
      windowId: validated.windowId,
      scheduledStartUtcMs: validated.scheduledStartUtcMs!,
      originalExpiryUtcMs: validated.originalExpiryUtcMs!,
    );
  }

  ReminderBackgroundWorkResult _classify(
    ReminderEvaluationResult result, {
    required ReminderWorkAttemptTarget target,
    required int attemptCount,
    required DateTime nowUtc,
  }) {
    if (result.items.any(
      (ReminderEvaluationItem item) =>
          item.outcome == ReminderEvaluationOutcome.ambiguousPersistence ||
          item.outcome == ReminderEvaluationOutcome.unresolved,
    )) {
      final Object error =
          result.items
              .firstWhere(
                (ReminderEvaluationItem item) =>
                    item.error != null ||
                    item.outcome ==
                        ReminderEvaluationOutcome.ambiguousPersistence ||
                    item.outcome == ReminderEvaluationOutcome.unresolved,
              )
              .error ??
          StateError('Reminder evaluation could not be resolved.');
      return ReminderBackgroundWorkResult.terminalFailure(
        error: error,
        stackTrace: StackTrace.current,
      );
    }

    final List<ReminderEvaluationItem> errors = result.items
        .where(
          (ReminderEvaluationItem item) =>
              item.outcome == ReminderEvaluationOutcome.error,
        )
        .toList();
    if (errors.isEmpty) {
      return const ReminderBackgroundWorkResult.succeeded();
    }
    final bool canRetry = errors.every(
      (ReminderEvaluationItem item) => item.safeToRetry,
    );
    if (canRetry &&
        _canRetry(
          attemptCount: attemptCount,
          nowUtc: nowUtc,
          expiryUtcMs: target.originalExpiryUtcMs,
        )) {
      return ReminderBackgroundWorkResult.retryableFailure(
        error: errors.first.error ?? StateError('Safe reminder failure.'),
      );
    }
    return ReminderBackgroundWorkResult.terminalFailure(
      error: errors.first.error ?? StateError('Reminder evaluation failed.'),
      stackTrace: StackTrace.current,
    );
  }

  bool _canRetry({
    required int attemptCount,
    required DateTime nowUtc,
    required int expiryUtcMs,
  }) =>
      attemptCount < maximumExecutions &&
      nowUtc.millisecondsSinceEpoch < expiryUtcMs;

  void _logResultErrors(ReminderEvaluationResult result) {
    for (final ReminderEvaluationItem item in result.items) {
      if (item.error == null &&
          item.outcome != ReminderEvaluationOutcome.ambiguousPersistence &&
          item.outcome != ReminderEvaluationOutcome.unresolved) {
        continue;
      }
      developer.log(
        'Reminder evaluation ${item.outcome.name} for '
        '${result.localDateKey}/${item.window?.id ?? 'unknown-window'}: '
        '${item.error ?? 'no diagnostic was provided'}',
        name: 'momentum.reminders.background',
        error: item.error,
      );
    }
  }

  void _logFailure(String message, Object error, StackTrace stackTrace) {
    developer.log(
      message,
      name: 'momentum.reminders.background',
      error: error,
      stackTrace: stackTrace,
    );
  }

  String _uniqueName(ReminderWorkAttemptTarget target) =>
      'momentum.reminder.${target.localDateKey}.${target.windowId}';
}
