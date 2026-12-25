import 'dart:developer' as developer;

import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_repository.dart';
import '../domain/reminder_catch_up_policy.dart';
import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_check_in_window.dart';
import '../domain/reminder_decision.dart';
import '../domain/reminder_decision_engine.dart';
import '../domain/reminder_evaluation_target.dart';
import '../domain/reminder_preferences.dart';
import '../domain/reminder_repository.dart';
import '../domain/reminder_task_context_summary.dart';
import 'reminder_debug_trace.dart';
import 'reminder_evaluation_result.dart';
import 'reminder_execution_diagnostics.dart';

abstract class ReminderEvaluationClock {
  DateTime now();
}

class SystemReminderEvaluationClock implements ReminderEvaluationClock {
  const SystemReminderEvaluationClock();

  @override
  DateTime now() => DateTime.now();
}

abstract class IanaReminderTimezoneSnapshot {
  String get identifier;
  DateTime localDateTimeAt(DateTime instant);
  DateTime resolveLocalStart({
    required DateTime civilDate,
    required int minuteOfDay,
  });
}

abstract class IanaTimezoneResolver {
  Future<IanaReminderTimezoneSnapshot> resolve();
}

enum ReminderDeliveryEligibility {
  eligible,
  remindersDisabled,
  windowDisabled,
  notDue,
  expired,
  opportunityExpiryUnavailable,
  staleOpportunity,
  quietHours,
  noPendingTasks,
}

class ReminderDeliveryValidation {
  const ReminderDeliveryValidation({
    required this.eligibility,
    this.pendingTaskCount,
    this.taskContextSummary,
  });

  final ReminderDeliveryEligibility eligibility;
  final int? pendingTaskCount;
  final ReminderTaskContextSummary? taskContextSummary;
}

class ReminderEvaluationCoordinator {
  ReminderEvaluationCoordinator({
    required ReminderRepository reminderRepository,
    required TaskRepository taskRepository,
    required ReminderEvaluationClock clock,
    required IanaTimezoneResolver timezoneResolver,
    ReminderDecisionEngine? decisionEngine,
  }) : _reminderRepository = reminderRepository,
       _taskRepository = taskRepository,
       _clock = clock,
       _timezoneResolver = timezoneResolver,
       _decisionEngine = decisionEngine ?? const ReminderDecisionEngine();

  static const Duration gracePeriod = Duration(minutes: 15);

  final ReminderRepository _reminderRepository;
  final TaskRepository _taskRepository;
  final ReminderEvaluationClock _clock;
  final IanaTimezoneResolver _timezoneResolver;
  final ReminderDecisionEngine _decisionEngine;

  Future<ReminderDeliveryValidation> revalidateForDelivery(
    ReminderCheckInRecord record, {
    bool includeTaskContext = true,
  }) async {
    final DateTime nowUtc = _clock.now().toUtc();
    final IanaReminderTimezoneSnapshot timezone = await _timezoneResolver
        .resolve();
    final DateTime localNow = timezone.localDateTimeAt(nowUtc);
    final String localDateKey = ReminderEvaluationTarget.dateKeyFor(localNow);
    if (localDateKey != record.localDateKey) {
      return const ReminderDeliveryValidation(
        eligibility: ReminderDeliveryEligibility.expired,
      );
    }

    final ReminderSettingsSnapshot settings = await _reminderRepository
        .getSettingsSnapshot();
    if (!settings.preferences.remindersEnabled) {
      return const ReminderDeliveryValidation(
        eligibility: ReminderDeliveryEligibility.remindersDisabled,
      );
    }

    ReminderCheckInWindow? window;
    for (final ReminderCheckInWindow candidate in settings.windows) {
      if (candidate.id == record.windowId) {
        window = candidate;
        break;
      }
    }
    if (window == null || !window.isEnabled) {
      return const ReminderDeliveryValidation(
        eligibility: ReminderDeliveryEligibility.windowDisabled,
      );
    }

    final int? expiryUtcMs = record.opportunityExpiryUtcMs;
    if (expiryUtcMs == null) {
      return const ReminderDeliveryValidation(
        eligibility: ReminderDeliveryEligibility.opportunityExpiryUnavailable,
      );
    }
    final DateTime expiryUtc = DateTime.fromMillisecondsSinceEpoch(
      expiryUtcMs,
      isUtc: true,
    );
    final int effectiveExpiryUtcMs = record.catchUpUntilUtcMs == null
        ? expiryUtcMs
        : <int>[
            expiryUtcMs,
            record.catchUpUntilUtcMs!,
          ].reduce((first, second) => first > second ? first : second);
    final DateTime deliveryDeadlineUtc = DateTime.fromMillisecondsSinceEpoch(
      effectiveExpiryUtcMs,
      isUtc: true,
    );
    final DateTime startUtc = expiryUtc.subtract(gracePeriod);
    final DateTime evaluatedAtUtc = DateTime.fromMillisecondsSinceEpoch(
      record.evaluatedAtUtcMs,
      isUtc: true,
    );
    if (evaluatedAtUtc.isBefore(startUtc) ||
        !evaluatedAtUtc.isBefore(deliveryDeadlineUtc)) {
      return const ReminderDeliveryValidation(
        eligibility: ReminderDeliveryEligibility.staleOpportunity,
      );
    }
    if (nowUtc.isBefore(startUtc)) {
      return const ReminderDeliveryValidation(
        eligibility: ReminderDeliveryEligibility.notDue,
      );
    }
    if (!nowUtc.isBefore(deliveryDeadlineUtc)) {
      return const ReminderDeliveryValidation(
        eligibility: ReminderDeliveryEligibility.expired,
      );
    }

    final List<Task> tasks = await _taskRepository.getAll();
    final ReminderDecision decision = _decisionEngine.decide(
      now: localNow,
      window: window,
      tasks: tasks,
      alreadyNotified: false,
      quietHoursEligible: ReminderCatchUpPolicy.isQuietHoursEligible(
        preferences: settings.preferences,
        localMinute: localNow.hour * 60 + localNow.minute,
      ),
    );
    final ReminderDeliveryEligibility eligibility = switch (decision.reason) {
      ReminderDecisionReason.eligible => ReminderDeliveryEligibility.eligible,
      ReminderDecisionReason.quietHours =>
        ReminderDeliveryEligibility.quietHours,
      ReminderDecisionReason.noPendingTasks =>
        ReminderDeliveryEligibility.noPendingTasks,
      ReminderDecisionReason.windowDisabled =>
        ReminderDeliveryEligibility.windowDisabled,
      ReminderDecisionReason.alreadyNotified =>
        ReminderDeliveryEligibility.staleOpportunity,
    };
    if (eligibility != ReminderDeliveryEligibility.eligible) {
      return ReminderDeliveryValidation(
        eligibility: eligibility,
        pendingTaskCount: decision.eligiblePendingTaskCount,
      );
    }
    if (!includeTaskContext) {
      return ReminderDeliveryValidation(
        eligibility: eligibility,
        pendingTaskCount: decision.eligiblePendingTaskCount,
      );
    }

    int? completedTodayTaskCount;
    try {
      final DateTime civilDate = DateTime(
        localNow.year,
        localNow.month,
        localNow.day,
      );
      final DateTime nextCivilDate = DateTime(
        localNow.year,
        localNow.month,
        localNow.day + 1,
      );
      final DateTime startUtc = timezone.resolveLocalStart(
        civilDate: civilDate,
        minuteOfDay: 0,
      );
      final DateTime endUtc = timezone.resolveLocalStart(
        civilDate: nextCivilDate,
        minuteOfDay: 0,
      );
      completedTodayTaskCount = await _taskRepository
          .countCompletedTasksBetween(
            startInclusive: startUtc,
            endExclusive: endUtc,
          );
    } catch (error, stackTrace) {
      developer.log(
        'Could not read task completion history for reminder content '
        '(${error.runtimeType}); using neutral progress wording.',
        name: 'momentum.reminders.content',
        error: error,
        stackTrace: stackTrace,
      );
    }

    final ReminderTaskContextSummary taskContextSummary =
        ReminderTaskContextSummary.fromTasks(
          tasks: tasks,
          localNow: localNow,
          completedTodayTaskCount: completedTodayTaskCount,
        );
    return ReminderDeliveryValidation(
      eligibility: eligibility,
      pendingTaskCount: decision.eligiblePendingTaskCount,
      taskContextSummary: taskContextSummary,
    );
  }

  Future<ReminderEvaluationResult> evaluatePass({
    ReminderEvaluationTarget? target,
    ReminderExecutionDiagnosticSession? diagnostics,
  }) async {
    final DateTime evaluationAtUtc = _clock.now().toUtc();
    reminderDebugTrace(
      'coordinator_evaluation_start',
      fields: <String, Object?>{
        'targetDate': target?.localDateKey,
        'targetWindowId': target?.windowId,
      },
    );
    await diagnostics?.record(
      ReminderExecutionDiagnosticType.eligibilityEvaluationStarted,
      occurredAtUtc: evaluationAtUtc,
      evaluationAtUtcMs: evaluationAtUtc.millisecondsSinceEpoch,
    );
    try {
      final ReminderEvaluationResult result = await _evaluatePass(
        target: target,
        sampledInstant: evaluationAtUtc,
      );
      reminderDebugTrace(
        'coordinator_evaluation_result',
        fields: <String, Object?>{
          'localDateKey': result.localDateKey,
          'timezoneIdentifier': result.timezoneIdentifier,
          'itemCount': result.items.length,
          'outcomes': result.items
              .map((ReminderEvaluationItem item) => item.outcome.name)
              .toList(),
        },
      );
      for (final ReminderEvaluationItem item in result.items) {
        await diagnostics?.record(
          ReminderExecutionDiagnosticType.eligibilityEvaluationCompleted,
          evaluationAtUtcMs: evaluationAtUtc.millisecondsSinceEpoch,
          outcomeCode: item.outcome.name,
          reasonCode: _diagnosticReason(item),
          eligiblePendingTaskCount: item.eligiblePendingTaskCount,
        );
      }
      return result;
    } catch (error) {
      await diagnostics?.record(
        ReminderExecutionDiagnosticType.eligibilityEvaluationCompleted,
        evaluationAtUtcMs: evaluationAtUtc.millisecondsSinceEpoch,
        outcomeCode: 'error',
        reasonCode: 'evaluation_error',
        errorType: error.runtimeType.toString(),
      );
      reminderDebugTrace(
        'coordinator_evaluation_failure',
        fields: <String, Object?>{'errorType': error.runtimeType.toString()},
      );
      rethrow;
    }
  }

  Future<ReminderEvaluationResult> _evaluatePass({
    ReminderEvaluationTarget? target,
    required DateTime sampledInstant,
  }) async {
    final DateTime sampledUtc = sampledInstant.toUtc();
    IanaReminderTimezoneSnapshot timezone;
    try {
      timezone = await _timezoneResolver.resolve();
    } catch (error) {
      return ReminderEvaluationResult(
        timezoneIdentifier: 'unknown',
        localDateKey: '',
        items: <ReminderEvaluationItem>[
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.unresolved,
            error: error,
          ),
        ],
      );
    }

    final DateTime localNow;
    try {
      localNow = timezone.localDateTimeAt(sampledUtc);
    } catch (error) {
      return ReminderEvaluationResult(
        timezoneIdentifier: timezone.identifier,
        localDateKey: '',
        items: <ReminderEvaluationItem>[
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.unresolved,
            error: error,
          ),
        ],
      );
    }
    final String localDateKey = ReminderEvaluationTarget.dateKeyFor(localNow);

    ReminderSettingsSnapshot settings;
    try {
      settings = await _reminderRepository.getSettingsSnapshot();
    } catch (error) {
      return ReminderEvaluationResult(
        timezoneIdentifier: timezone.identifier,
        localDateKey: localDateKey,
        items: <ReminderEvaluationItem>[
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.unresolved,
            error: error,
          ),
        ],
      );
    }

    if (!settings.preferences.remindersEnabled) {
      return ReminderEvaluationResult(
        timezoneIdentifier: timezone.identifier,
        localDateKey: localDateKey,
        items: const <ReminderEvaluationItem>[
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.globalDisabled,
          ),
        ],
      );
    }

    final List<ReminderCheckInWindow> windows =
        List<ReminderCheckInWindow>.of(settings.windows)..sort(
          (ReminderCheckInWindow first, ReminderCheckInWindow second) =>
              (first.localHour * 60 + first.localMinute).compareTo(
                second.localHour * 60 + second.localMinute,
              ),
        );
    if (target != null) {
      final int targetIndex = windows.indexWhere(
        (ReminderCheckInWindow window) => window.id == target.windowId,
      );
      final ReminderCheckInWindow? targetWindow = targetIndex < 0
          ? null
          : windows[targetIndex];
      if (target.localDateKey != localDateKey || targetWindow == null) {
        return ReminderEvaluationResult(
          timezoneIdentifier: timezone.identifier,
          localDateKey: localDateKey,
          items: <ReminderEvaluationItem>[
            ReminderEvaluationItem(
              outcome: ReminderEvaluationOutcome.skipped,
              window: targetWindow,
            ),
          ],
        );
      }
      windows.removeWhere(
        (ReminderCheckInWindow window) => window.id != target.windowId,
      );
    }

    final DateTime civilDate = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
    );
    final List<ReminderCheckInWindow> dueEnabledWindows =
        <ReminderCheckInWindow>[];
    final Map<String, DateTime> dueWindowEndById = <String, DateTime>{};
    final Map<String, DateTime?> dueWindowCatchUpById = <String, DateTime?>{};
    final Map<String, DateTime> dueWindowDeadlineById = <String, DateTime>{};
    final List<ReminderEvaluationItem> items = <ReminderEvaluationItem>[];

    for (final ReminderCheckInWindow window in windows) {
      final int minuteOfDay = window.localHour * 60 + window.localMinute;
      final DateTime windowStart;
      final DateTime windowEnd;
      final DateTime? catchUpUntil;
      if (target?.windowId == window.id &&
          target?.scheduledStartUtcMs != null) {
        windowStart = DateTime.fromMillisecondsSinceEpoch(
          target!.scheduledStartUtcMs!,
          isUtc: true,
        );
        windowEnd = DateTime.fromMillisecondsSinceEpoch(
          target.originalExpiryUtcMs!,
          isUtc: true,
        );
        catchUpUntil = target.catchUpUntilUtcMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                target.catchUpUntilUtcMs!,
                isUtc: true,
              );
      } else {
        try {
          windowStart = timezone.resolveLocalStart(
            civilDate: civilDate,
            minuteOfDay: minuteOfDay,
          );
        } catch (error) {
          items.add(
            ReminderEvaluationItem(
              outcome: ReminderEvaluationOutcome.unresolved,
              window: window,
              error: error,
            ),
          );
          continue;
        }
        windowEnd = windowStart.add(gracePeriod);
        catchUpUntil = null;
      }
      if (sampledUtc.isBefore(windowStart)) {
        items.add(
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.notDue,
            window: window,
          ),
        );
        continue;
      }
      final DateTime deliveryDeadline =
          catchUpUntil != null && catchUpUntil.isAfter(windowEnd)
          ? catchUpUntil
          : windowEnd;
      if (!sampledUtc.isBefore(deliveryDeadline)) {
        items.add(
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.outsideGracePeriod,
            window: window,
          ),
        );
        continue;
      }
      dueWindowEndById[window.id] = windowEnd;
      dueWindowCatchUpById[window.id] = catchUpUntil;
      dueWindowDeadlineById[window.id] = deliveryDeadline;

      if (!window.isEnabled) {
        try {
          final ReminderDecisionPersistenceResult persisted =
              await _reminderRepository.claimAndRecordDecision(
                localDateKey: localDateKey,
                windowId: window.id,
                windowMinuteOfDay: minuteOfDay,
                evaluatedAtUtcMs: sampledUtc.millisecondsSinceEpoch,
                opportunityExpiryUtcMs: windowEnd
                    .toUtc()
                    .millisecondsSinceEpoch,
                catchUpUntilUtcMs: catchUpUntil?.millisecondsSinceEpoch,
                decisionCode: ReminderDecisionReason.windowDisabled,
              );
          items.add(
            ReminderEvaluationItem(
              outcome: _persistenceOutcome(
                persisted.outcome,
                fallback: ReminderEvaluationOutcome.windowDisabled,
              ),
              window: window,
              record: persisted.record,
              decisionReason: ReminderDecisionReason.windowDisabled,
            ),
          );
        } catch (error) {
          final _PersistenceRereadResult reread =
              await _rereadAfterAmbiguousPersistence(localDateKey, window.id);
          final bool knownNotCommitted =
              reread.succeeded && reread.record == null;
          items.add(
            ReminderEvaluationItem(
              outcome: knownNotCommitted
                  ? ReminderEvaluationOutcome.error
                  : ReminderEvaluationOutcome.ambiguousPersistence,
              window: window,
              error: reread.readError == null
                  ? error
                  : StateError(
                      'Reminder persistence failed and ledger verification '
                      'also failed: $error; ${reread.readError}',
                    ),
              record: reread.record,
              decisionReason: ReminderDecisionReason.windowDisabled,
              safeToRetry: knownNotCommitted,
              retryUntilUtc: knownNotCommitted ? windowEnd : null,
            ),
          );
        }
        continue;
      }

      ReminderCheckInRecord? existing;
      try {
        existing = await _reminderRepository.getCheckInRecord(
          localDateKey: localDateKey,
          windowId: window.id,
        );
      } catch (error) {
        items.add(
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.error,
            window: window,
            error: error,
            safeToRetry: true,
            retryUntilUtc: dueWindowDeadlineById[window.id],
          ),
        );
        continue;
      }
      if (existing != null) {
        if (existing.state == ReminderCheckInState.ready &&
            existing.decisionCode == null &&
            existing.attemptCount == 0) {
          dueEnabledWindows.add(window);
          continue;
        }
        items.add(
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.duplicate,
            window: window,
            record: existing,
            decisionReason: existing.decisionCode,
          ),
        );
        continue;
      }
      dueEnabledWindows.add(window);
    }

    if (dueEnabledWindows.isEmpty) {
      if (items.isEmpty) {
        items.add(
          const ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.skipped,
          ),
        );
      }
      return ReminderEvaluationResult(
        timezoneIdentifier: timezone.identifier,
        localDateKey: localDateKey,
        items: items,
      );
    }

    List<Task> tasks;
    try {
      tasks = await _taskRepository.getAll();
    } catch (error) {
      for (final ReminderCheckInWindow window in dueEnabledWindows) {
        items.add(
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.error,
            window: window,
            error: error,
            safeToRetry: true,
            retryUntilUtc: dueWindowDeadlineById[window.id],
          ),
        );
      }
      return ReminderEvaluationResult(
        timezoneIdentifier: timezone.identifier,
        localDateKey: localDateKey,
        items: items,
      );
    }

    final int localMinute = localNow.hour * 60 + localNow.minute;
    final bool quietHoursEligible = ReminderCatchUpPolicy.isQuietHoursEligible(
      preferences: settings.preferences,
      localMinute: localMinute,
    );

    for (final ReminderCheckInWindow window in dueEnabledWindows) {
      final int minuteOfDay = window.localHour * 60 + window.localMinute;
      final ReminderDecision decision;
      try {
        decision = _decisionEngine.decide(
          now: localNow,
          window: window,
          tasks: tasks,
          alreadyNotified: false,
          quietHoursEligible: quietHoursEligible,
        );
      } catch (error) {
        items.add(
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.error,
            window: window,
            error: error,
            safeToRetry: true,
            retryUntilUtc: dueWindowDeadlineById[window.id],
          ),
        );
        continue;
      }
      try {
        final ReminderDecisionPersistenceResult persisted =
            await _reminderRepository.claimAndRecordDecision(
              localDateKey: localDateKey,
              windowId: window.id,
              windowMinuteOfDay: minuteOfDay,
              evaluatedAtUtcMs: sampledUtc.millisecondsSinceEpoch,
              opportunityExpiryUtcMs: dueWindowEndById[window.id]!
                  .toUtc()
                  .millisecondsSinceEpoch,
              catchUpUntilUtcMs:
                  dueWindowCatchUpById[window.id]?.millisecondsSinceEpoch,
              decisionCode: decision.reason,
            );
        items.add(
          ReminderEvaluationItem(
            outcome: _persistenceOutcome(persisted.outcome),
            window: window,
            record: persisted.record,
            decisionReason: decision.reason,
            eligiblePendingTaskCount: decision.eligiblePendingTaskCount,
          ),
        );
      } catch (error) {
        final _PersistenceRereadResult reread =
            await _rereadAfterAmbiguousPersistence(localDateKey, window.id);
        final bool knownNotCommitted =
            reread.succeeded && reread.record == null;
        items.add(
          ReminderEvaluationItem(
            outcome: knownNotCommitted
                ? ReminderEvaluationOutcome.error
                : ReminderEvaluationOutcome.ambiguousPersistence,
            window: window,
            error: reread.readError == null
                ? error
                : StateError(
                    'Reminder persistence failed and ledger verification '
                    'also failed: $error; ${reread.readError}',
                  ),
            record: reread.record,
            decisionReason: decision.reason,
            eligiblePendingTaskCount: decision.eligiblePendingTaskCount,
            safeToRetry: knownNotCommitted,
            retryUntilUtc: knownNotCommitted
                ? dueWindowDeadlineById[window.id]
                : null,
          ),
        );
      }
    }

    return ReminderEvaluationResult(
      timezoneIdentifier: timezone.identifier,
      localDateKey: localDateKey,
      items: items,
    );
  }

  Future<DateTime?> nextWindowStart() async {
    final DateTime sampledUtc = _clock.now().toUtc();
    final IanaReminderTimezoneSnapshot timezone = await _timezoneResolver
        .resolve();
    final DateTime localNow = timezone.localDateTimeAt(sampledUtc);
    final ReminderSettingsSnapshot settings = await _reminderRepository
        .getSettingsSnapshot();
    if (!settings.preferences.remindersEnabled) return null;
    final DateTime localDate = DateTime.utc(
      localNow.year,
      localNow.month,
      localNow.day,
    );

    DateTime? next;
    for (int dayOffset = 0; dayOffset < 3; dayOffset++) {
      final DateTime civilDate = DateTime.utc(
        localDate.year,
        localDate.month,
        localDate.day + dayOffset,
      );
      for (final ReminderCheckInWindow window in settings.windows) {
        if (!window.isEnabled) continue;
        final DateTime start = timezone.resolveLocalStart(
          civilDate: civilDate,
          minuteOfDay: window.localHour * 60 + window.localMinute,
        );
        if (!start.isAfter(sampledUtc)) continue;
        if (next == null || start.isBefore(next)) next = start;
      }
      if (next != null) return next;
    }
    return null;
  }

  Future<_PersistenceRereadResult> _rereadAfterAmbiguousPersistence(
    String localDateKey,
    String windowId,
  ) async {
    try {
      return _PersistenceRereadResult(
        succeeded: true,
        record: await _reminderRepository.getCheckInRecord(
          localDateKey: localDateKey,
          windowId: windowId,
        ),
      );
    } catch (error) {
      return _PersistenceRereadResult(succeeded: false, readError: error);
    }
  }

  String _diagnosticReason(ReminderEvaluationItem item) {
    final ReminderDecisionReason? reason =
        item.decisionReason ?? item.record?.decisionCode;
    if (reason != null) return reminderDecisionReasonCode(reason);

    return switch (item.outcome) {
      ReminderEvaluationOutcome.globalDisabled => 'reminders_disabled',
      ReminderEvaluationOutcome.windowDisabled => 'window_disabled',
      ReminderEvaluationOutcome.notDue => 'not_due',
      ReminderEvaluationOutcome.outsideGracePeriod => 'opportunity_expired',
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

  ReminderEvaluationOutcome _persistenceOutcome(
    ReminderDecisionPersistenceOutcome outcome, {
    ReminderEvaluationOutcome? fallback,
  }) {
    switch (outcome) {
      case ReminderDecisionPersistenceOutcome.claimed:
        return fallback ?? ReminderEvaluationOutcome.evaluated;
      case ReminderDecisionPersistenceOutcome.recoveredProvisional:
        return ReminderEvaluationOutcome.recoveredProvisional;
      case ReminderDecisionPersistenceOutcome.duplicate:
        return ReminderEvaluationOutcome.duplicate;
    }
  }
}

class _PersistenceRereadResult {
  const _PersistenceRereadResult({
    required this.succeeded,
    this.record,
    this.readError,
  });

  final bool succeeded;
  final ReminderCheckInRecord? record;
  final Object? readError;
}
