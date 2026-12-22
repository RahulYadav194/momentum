import 'dart:developer' as developer;

import 'package:uuid/uuid.dart';

import '../data/reminder_notification_service.dart';
import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_decision.dart';
import '../domain/reminder_evaluation_target.dart';
import 'reminder_debug_trace.dart';
import 'reminder_evaluation_coordinator.dart';
import 'reminder_evaluation_result.dart';
import 'reminder_execution_diagnostics.dart';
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
    this.completionReason,
  });

  const ReminderBackgroundWorkResult.succeeded({String? reason})
    : this._(
        outcome: ReminderBackgroundWorkOutcome.succeeded,
        completionReason: reason,
      );

  const ReminderBackgroundWorkResult.retryableFailure({
    required Object error,
    String? reason,
  }) : this._(
         outcome: ReminderBackgroundWorkOutcome.retryableFailure,
         error: error,
         completionReason: reason,
       );

  const ReminderBackgroundWorkResult.terminalFailure({
    required Object error,
    required StackTrace stackTrace,
    String? reason,
  }) : this._(
         outcome: ReminderBackgroundWorkOutcome.terminalFailure,
         error: error,
         stackTrace: stackTrace,
         completionReason: reason,
       );

  final ReminderBackgroundWorkOutcome outcome;
  final Object? error;
  final StackTrace? stackTrace;
  final String? completionReason;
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
    this.closeDiagnostics = _closeNoop,
    ReminderExecutionDiagnosticStore? diagnosticStore,
  }) : diagnosticStore =
           diagnosticStore ?? const NoOpReminderExecutionDiagnosticStore();

  final ReminderEvaluationCoordinator coordinator;
  final ReminderWorkAttemptStore attemptStore;
  final ReminderNotificationDeliveryService notificationDeliveryService;
  final ReminderNotificationService notificationService;
  final ReminderEvaluationClock clock;
  final Future<void> Function(String runningUniqueName) reconcile;
  final Future<void> Function() close;
  final Future<void> Function() closeDiagnostics;
  final ReminderExecutionDiagnosticStore diagnosticStore;
}

Future<void> _closeNoop() async {}

class ReminderBackgroundEvaluationWorker {
  ReminderBackgroundEvaluationWorker({
    Future<ReminderBackgroundWorkDependencies> Function()? openDependencies,
    Future<ReminderBackgroundWorkDependencies> Function(
      ReminderExecutionDiagnosticConnection? diagnosticConnection,
    )?
    openDependenciesWithDiagnostics,
    Future<ReminderExecutionDiagnosticConnection> Function()?
    openDiagnosticConnection,
    DateTime Function()? nowUtc,
    String Function()? executionIdFactory,
  }) : assert(
         openDependencies != null || openDependenciesWithDiagnostics != null,
       ),
       _openDependencies = openDependencies,
       _openDependenciesWithDiagnostics = openDependenciesWithDiagnostics,
       _openDiagnosticConnection = openDiagnosticConnection,
       _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _executionIdFactory = executionIdFactory ?? const Uuid().v4;

  static const String taskName = 'momentum.reminder.evaluate.v1';
  static const int maximumExecutions = 3;

  final Future<ReminderBackgroundWorkDependencies> Function()?
  _openDependencies;
  final Future<ReminderBackgroundWorkDependencies> Function(
    ReminderExecutionDiagnosticConnection? diagnosticConnection,
  )?
  _openDependenciesWithDiagnostics;
  final Future<ReminderExecutionDiagnosticConnection> Function()?
  _openDiagnosticConnection;
  final DateTime Function() _nowUtc;
  final String Function() _executionIdFactory;

  Future<ReminderBackgroundWorkResult> run(
    Map<String, dynamic>? inputData,
  ) async {
    final DateTime workerStartedAtUtc = _nowUtc().toUtc();
    final String executionId = _executionIdFactory();
    reminderDebugTrace(
      'worker_entry',
      fields: <String, Object?>{'hasInputData': inputData != null},
    );
    late ReminderWorkAttemptTarget target;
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
        reason: 'invalid_work_input',
      );
    }

    reminderDebugTrace(
      'worker_dependencies_start',
      fields: <String, Object?>{
        'localDateKey': target.localDateKey,
        'windowId': target.windowId,
      },
    );
    ReminderExecutionDiagnosticConnection? diagnosticConnection;
    if (_openDiagnosticConnection != null) {
      try {
        diagnosticConnection = await _openDiagnosticConnection();
      } catch (error, stackTrace) {
        _logFailure(
          'Could not initialize reminder diagnostics.',
          error,
          stackTrace,
        );
      }
    }

    ReminderExecutionDiagnosticSession? diagnostics;
    if (diagnosticConnection != null) {
      diagnostics = _createDiagnosticsSession(
        diagnosticConnection.store,
        executionId: executionId,
        target: target,
      );
      await diagnostics.record(
        ReminderExecutionDiagnosticType.workerEntered,
        occurredAtUtc: workerStartedAtUtc,
        opportunityExpired:
            workerStartedAtUtc.millisecondsSinceEpoch >=
            target.originalExpiryUtcMs,
      );
    }

    final ReminderBackgroundWorkDependencies dependencies;
    try {
      if (_openDependenciesWithDiagnostics != null) {
        dependencies = await _openDependenciesWithDiagnostics(
          diagnosticConnection,
        );
      } else {
        dependencies = await _openDependencies!();
      }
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
      final ReminderBackgroundWorkResult failure =
          ReminderBackgroundWorkResult.terminalFailure(
            error: error,
            stackTrace: stackTrace,
            reason: 'dependency_initialization_failed',
          );
      if (diagnostics != null) {
        await diagnostics.record(
          ReminderExecutionDiagnosticType.dependenciesReady,
          outcomeCode: 'failed',
          reasonCode: 'dependency_initialization_failed',
          errorType: error.runtimeType.toString(),
        );
        final DateTime completedAtUtc = _nowUtc().toUtc();
        await diagnostics.record(
          ReminderExecutionDiagnosticType.workerCompleted,
          occurredAtUtc: completedAtUtc,
          outcomeCode: failure.outcome.name,
          reasonCode: failure.completionReason,
          durationMs: completedAtUtc
              .difference(workerStartedAtUtc)
              .inMilliseconds,
          errorType: error.runtimeType.toString(),
        );
        try {
          await diagnosticConnection!.close();
        } catch (closeError) {
          developer.log(
            'Could not close the reminder diagnostic connection '
            '(${closeError.runtimeType}).',
            name: 'momentum.reminders.diagnostics',
          );
        }
      }
      return failure;
    }

    diagnostics ??= _createDiagnosticsSession(
      dependencies.diagnosticStore,
      executionId: executionId,
      target: target,
    );
    if (diagnosticConnection == null) {
      await diagnostics.record(
        ReminderExecutionDiagnosticType.workerEntered,
        occurredAtUtc: workerStartedAtUtc,
        opportunityExpired:
            workerStartedAtUtc.millisecondsSinceEpoch >=
            target.originalExpiryUtcMs,
      );
    }
    await diagnostics.record(
      ReminderExecutionDiagnosticType.dependenciesReady,
      outcomeCode: 'ready',
    );
    await diagnostics.record(
      ReminderExecutionDiagnosticType.targetValidated,
      outcomeCode: 'valid',
    );

    ReminderWorkAttemptReservation? reservation;
    ReminderBackgroundWorkResult result =
        const ReminderBackgroundWorkResult.succeeded();
    try {
      final DateTime reservationStartedAtUtc = dependencies.clock.now().toUtc();
      await diagnostics.record(
        ReminderExecutionDiagnosticType.attemptReservationStarted,
        occurredAtUtc: reservationStartedAtUtc,
      );
      reminderDebugTrace(
        'work_attempt_reservation_start',
        fields: <String, Object?>{
          'localDateKey': target.localDateKey,
          'windowId': target.windowId,
        },
      );
      try {
        reservation = await dependencies.attemptStore.reserveExecution(
          target: target,
          nowUtcMs: reservationStartedAtUtc.millisecondsSinceEpoch,
        );
      } catch (error) {
        await diagnostics.record(
          ReminderExecutionDiagnosticType.attemptReservationCompleted,
          outcomeCode: 'error',
          reasonCode: 'attempt_reservation_failed',
          errorType: error.runtimeType.toString(),
        );
        rethrow;
      }
      final ReminderWorkAttemptTarget? durableTarget = reservation.target;
      if (durableTarget != null) {
        target = durableTarget;
        diagnostics = _createDiagnosticsSession(
          diagnosticConnection?.store ?? dependencies.diagnosticStore,
          executionId: executionId,
          target: target,
        );
      }
      final DateTime reservationCompletedAtUtc = _nowUtc().toUtc();
      await diagnostics.record(
        ReminderExecutionDiagnosticType.attemptReservationCompleted,
        occurredAtUtc: reservationCompletedAtUtc,
        outcomeCode: reservation.status.name,
        attemptReservationStatus: reservation.status.name,
        attemptCount: reservation.attemptCount,
        opportunityExpired:
            reservationCompletedAtUtc.millisecondsSinceEpoch >=
            target.effectiveCatchUpUntilUtcMs,
      );
      for (final ReminderCoalescedOpportunity coalescedOpportunity
          in reservation.coalescedOpportunities) {
        await diagnostics.recordForOpportunity(
          windowId: coalescedOpportunity.windowId,
          scheduledStartUtcMs: coalescedOpportunity.scheduledStartUtcMs,
          originalExpiryUtcMs: coalescedOpportunity.originalExpiryUtcMs,
          catchUpUntilUtcMs: coalescedOpportunity.catchUpUntilUtcMs,
          type: ReminderExecutionDiagnosticType.deliverySkipped,
          outcomeCode: 'superseded',
          reasonCode: 'coalesced_into_${target.windowId}',
        );
      }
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
          await diagnostics.record(
            ReminderExecutionDiagnosticType.deliverySkipped,
            reasonCode: 'stale_or_mismatched_opportunity',
            outcomeCode: reservation.status.name,
          );
          result = const ReminderBackgroundWorkResult.succeeded(
            reason: 'stale_or_mismatched_opportunity',
          );
          break;
        case ReminderWorkAttemptReservationStatus.expired:
          final bool opportunityExpired =
              reservationCompletedAtUtc.millisecondsSinceEpoch >=
              target.effectiveCatchUpUntilUtcMs;
          final String reason = opportunityExpired
              ? 'opportunity_expired_before_reservation'
              : 'opportunity_not_yet_due';
          await diagnostics.record(
            ReminderExecutionDiagnosticType.deliverySkipped,
            reasonCode: reason,
            outcomeCode: reservation.status.name,
            opportunityExpired: opportunityExpired,
          );
          result = ReminderBackgroundWorkResult.succeeded(reason: reason);
          break;
        case ReminderWorkAttemptReservationStatus.alreadyInProgress:
          await diagnostics.record(
            ReminderExecutionDiagnosticType.deliverySkipped,
            reasonCode: 'attempt_already_in_progress',
            outcomeCode: reservation.status.name,
          );
          final DateTime nowUtc = dependencies.clock.now().toUtc();
          result =
              _canRetry(
                attemptCount: reservation.attemptCount,
                nowUtc: nowUtc,
                expiryUtcMs: target.effectiveCatchUpUntilUtcMs,
              )
              ? ReminderBackgroundWorkResult.retryableFailure(
                  error: StateError(
                    'The matching reminder work attempt is still in progress.',
                  ),
                  reason: 'attempt_already_in_progress',
                )
              : ReminderBackgroundWorkResult.terminalFailure(
                  error: StateError(
                    'The in-progress reminder attempt cannot be retried '
                    'within its original execution bounds.',
                  ),
                  stackTrace: StackTrace.current,
                  reason: 'attempt_already_in_progress',
                );
          break;
        case ReminderWorkAttemptReservationStatus.exhausted:
          await diagnostics.record(
            ReminderExecutionDiagnosticType.deliverySkipped,
            reasonCode: 'attempt_limit_exhausted',
            outcomeCode: reservation.status.name,
          );
          result = ReminderBackgroundWorkResult.terminalFailure(
            error: StateError(
              'The reminder opportunity exhausted its '
              '$maximumExecutions execution budget.',
            ),
            stackTrace: StackTrace.current,
            reason: 'attempt_limit_exhausted',
          );
          break;
        case ReminderWorkAttemptReservationStatus.coalesced:
          await diagnostics.record(
            ReminderExecutionDiagnosticType.deliverySkipped,
            reasonCode:
                'opportunity_coalesced_into_'
                '${reservation.coalescedIntoWindowId ?? 'another_window'}',
            outcomeCode: reservation.status.name,
          );
          result = const ReminderBackgroundWorkResult.succeeded(
            reason: 'opportunity_coalesced',
          );
          break;
        case ReminderWorkAttemptReservationStatus.alreadyProcessed:
          await diagnostics.record(
            ReminderExecutionDiagnosticType.deliverySkipped,
            reasonCode: 'opportunity_already_processed',
            outcomeCode: reservation.status.name,
          );
          result = const ReminderBackgroundWorkResult.succeeded(
            reason: 'opportunity_already_processed',
          );
          break;
        case ReminderWorkAttemptReservationStatus.reserved:
          result = await _evaluateReservedAttempt(
            target: target,
            reservation: reservation,
            dependencies: dependencies,
            diagnostics: diagnostics,
          );
          break;
      }
    } catch (error, stackTrace) {
      _logFailure('Background reminder evaluation failed.', error, stackTrace);
      result = ReminderBackgroundWorkResult.terminalFailure(
        error: error,
        stackTrace: stackTrace,
        reason: 'worker_execution_failed',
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
                expiryUtcMs: target.effectiveCatchUpUntilUtcMs,
              );
          result = retryable
              ? ReminderBackgroundWorkResult.retryableFailure(
                  error: error,
                  reason: 'reconciliation_failed',
                )
              : ReminderBackgroundWorkResult.terminalFailure(
                  error: error,
                  stackTrace: stackTrace,
                  reason: 'reconciliation_failed',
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
            reason: 'attempt_finish_failed',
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
          reason: 'dependency_close_failed',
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
    final DateTime workerCompletedAtUtc = _nowUtc().toUtc();
    await diagnostics!.record(
      ReminderExecutionDiagnosticType.workerCompleted,
      occurredAtUtc: workerCompletedAtUtc,
      outcomeCode: result.outcome.name,
      reasonCode: result.completionReason,
      durationMs: workerCompletedAtUtc
          .difference(workerStartedAtUtc)
          .inMilliseconds,
      errorType: result.error?.runtimeType.toString(),
    );
    try {
      if (diagnosticConnection != null) {
        await diagnosticConnection.close();
      } else {
        await dependencies.closeDiagnostics();
      }
    } catch (error) {
      developer.log(
        'Could not close the reminder diagnostic connection '
        '(${error.runtimeType}).',
        name: 'momentum.reminders.diagnostics',
      );
    }
    return result;
  }

  ReminderExecutionDiagnosticSession _createDiagnosticsSession(
    ReminderExecutionDiagnosticStore store, {
    required String executionId,
    required ReminderWorkAttemptTarget target,
  }) => ReminderExecutionDiagnosticSession(
    store: store,
    executionId: executionId,
    localDateKey: target.localDateKey,
    windowId: target.windowId,
    scheduledStartUtcMs: target.scheduledStartUtcMs,
    originalExpiryUtcMs: target.originalExpiryUtcMs,
    catchUpUntilUtcMs: target.catchUpUntilUtcMs,
    nowUtc: () => _nowUtc().toUtc(),
  );

  Future<ReminderBackgroundWorkResult> _evaluateReservedAttempt({
    required ReminderWorkAttemptTarget target,
    required ReminderWorkAttemptReservation reservation,
    required ReminderBackgroundWorkDependencies dependencies,
    required ReminderExecutionDiagnosticSession diagnostics,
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
              catchUpUntilUtcMs: target.catchUpUntilUtcMs,
            ),
            diagnostics: diagnostics,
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
      for (final ReminderEvaluationItem item in evaluation.items) {
        final ReminderCheckInRecord? record = item.record;
        if (record == null) continue;
        final ReminderOpportunityState opportunityState =
            switch (record.state) {
              ReminderCheckInState.ready =>
                record.decisionCode == ReminderDecisionReason.eligible
                    ? ReminderOpportunityState.eligible
                    : ReminderOpportunityState.permanentlySkipped,
              ReminderCheckInState.suppressed =>
                ReminderOpportunityState.permanentlySkipped,
              ReminderCheckInState.expired => ReminderOpportunityState.expired,
              ReminderCheckInState.submitting =>
                ReminderOpportunityState.submitting,
              ReminderCheckInState.acceptedByPlatform =>
                ReminderOpportunityState.platformAccepted,
              ReminderCheckInState.failed =>
                ReminderOpportunityState.submissionFailed,
              ReminderCheckInState.unknown =>
                ReminderOpportunityState.outcomeUnknown,
            };
        await dependencies.attemptStore.setOpportunityState(
          target: target,
          state: opportunityState,
          nowUtcMs: dependencies.clock.now().toUtc().millisecondsSinceEpoch,
        );
      }
      _logResultErrors(evaluation);
      result = _classify(
        evaluation,
        target: target,
        attemptCount: reservation.attemptCount,
        nowUtc: dependencies.clock.now().toUtc(),
      );
      String? completionReason;
      for (final ReminderEvaluationItem item in evaluation.items) {
        final ReminderCheckInRecord? record = item.record;
        if (record != null &&
            record.state == ReminderCheckInState.ready &&
            record.decisionCode == ReminderDecisionReason.eligible) {
          final ReminderNotificationDeliveryOutcome deliveryOutcome =
              await dependencies.notificationDeliveryService.deliverPersisted(
                localDateKey: record.localDateKey,
                windowId: record.windowId,
                diagnostics: diagnostics,
              );
          completionReason =
              deliveryOutcome ==
                  ReminderNotificationDeliveryOutcome.acceptedByPlatform
              ? 'platform_accepted'
              : deliveryOutcome.name;
        }
      }
      if (completionReason == null && evaluation.items.isNotEmpty) {
        completionReason = _evaluationReason(evaluation.items.first);
      }
      if (result.outcome == ReminderBackgroundWorkOutcome.succeeded &&
          completionReason != null) {
        result = ReminderBackgroundWorkResult.succeeded(
          reason: completionReason,
        );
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

  String _evaluationReason(ReminderEvaluationItem item) {
    final ReminderDecisionReason? reason =
        item.decisionReason ?? item.record?.decisionCode;
    if (reason != null) return reminderDecisionReasonCode(reason);

    return switch (item.outcome) {
      ReminderEvaluationOutcome.globalDisabled => 'reminders_disabled',
      ReminderEvaluationOutcome.notDue => 'not_due',
      ReminderEvaluationOutcome.outsideGracePeriod => 'opportunity_expired',
      ReminderEvaluationOutcome.windowDisabled => 'window_disabled',
      ReminderEvaluationOutcome.duplicate => 'already_evaluated',
      ReminderEvaluationOutcome.skipped => 'stale_or_mismatched_opportunity',
      ReminderEvaluationOutcome.evaluated => 'eligible',
      ReminderEvaluationOutcome.recoveredProvisional =>
        'provisional_decision_recovered',
      ReminderEvaluationOutcome.ambiguousPersistence => 'ambiguous_persistence',
      ReminderEvaluationOutcome.unresolved => 'evaluation_unresolved',
      ReminderEvaluationOutcome.error => 'evaluation_error',
    };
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
    final Object? catchUpUntilUtcMs = inputData?['catchUpUntilUtcMs'];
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
      catchUpUntilUtcMs: catchUpUntilUtcMs is int
          ? catchUpUntilUtcMs
          : originalExpiryUtcMs,
    );
    return ReminderWorkAttemptTarget(
      localDateKey: validated.localDateKey,
      windowId: validated.windowId,
      scheduledStartUtcMs: validated.scheduledStartUtcMs!,
      originalExpiryUtcMs: validated.originalExpiryUtcMs!,
      catchUpUntilUtcMs: validated.catchUpUntilUtcMs,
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
          expiryUtcMs: target.effectiveCatchUpUntilUtcMs,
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
        '${result.localDateKey}/${item.window?.id ?? 'unknown-window'} '
        '(${item.error?.runtimeType ?? 'no diagnostic provided'}).',
        name: 'momentum.reminders.background',
      );
    }
  }

  void _logFailure(String message, Object error, StackTrace stackTrace) {
    developer.log(
      '$message (${error.runtimeType}).',
      name: 'momentum.reminders.background',
      stackTrace: stackTrace,
    );
  }

  String _uniqueName(ReminderWorkAttemptTarget target) =>
      'momentum.reminder.${target.localDateKey}.${target.windowId}';
}
