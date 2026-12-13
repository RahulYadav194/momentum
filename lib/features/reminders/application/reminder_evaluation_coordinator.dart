import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_repository.dart';
import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_check_in_window.dart';
import '../domain/reminder_decision.dart';
import '../domain/reminder_decision_engine.dart';
import '../domain/reminder_evaluation_target.dart';
import '../domain/reminder_preferences.dart';
import '../domain/reminder_repository.dart';
import 'reminder_debug_trace.dart';
import 'reminder_evaluation_result.dart';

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

  Future<ReminderDeliveryEligibility> revalidateForDelivery(
    ReminderCheckInRecord record,
  ) async {
    final DateTime nowUtc = _clock.now().toUtc();
    final IanaReminderTimezoneSnapshot timezone = await _timezoneResolver
        .resolve();
    final DateTime localNow = timezone.localDateTimeAt(nowUtc);
    final String localDateKey = ReminderEvaluationTarget.dateKeyFor(localNow);
    if (localDateKey != record.localDateKey) {
      return ReminderDeliveryEligibility.expired;
    }

    final ReminderSettingsSnapshot settings = await _reminderRepository
        .getSettingsSnapshot();
    if (!settings.preferences.remindersEnabled) {
      return ReminderDeliveryEligibility.remindersDisabled;
    }

    ReminderCheckInWindow? window;
    for (final ReminderCheckInWindow candidate in settings.windows) {
      if (candidate.id == record.windowId) {
        window = candidate;
        break;
      }
    }
    if (window == null || !window.isEnabled) {
      return ReminderDeliveryEligibility.windowDisabled;
    }

    final int? expiryUtcMs = record.opportunityExpiryUtcMs;
    if (expiryUtcMs == null) {
      return ReminderDeliveryEligibility.opportunityExpiryUnavailable;
    }
    final DateTime expiryUtc = DateTime.fromMillisecondsSinceEpoch(
      expiryUtcMs,
      isUtc: true,
    );
    final DateTime startUtc = expiryUtc.subtract(gracePeriod);
    final DateTime evaluatedAtUtc = DateTime.fromMillisecondsSinceEpoch(
      record.evaluatedAtUtcMs,
      isUtc: true,
    );
    if (evaluatedAtUtc.isBefore(startUtc) ||
        !evaluatedAtUtc.isBefore(expiryUtc)) {
      return ReminderDeliveryEligibility.staleOpportunity;
    }
    if (nowUtc.isBefore(startUtc)) {
      return ReminderDeliveryEligibility.notDue;
    }
    if (!nowUtc.isBefore(expiryUtc)) {
      return ReminderDeliveryEligibility.expired;
    }

    final List<Task> tasks = await _taskRepository.getAll();
    final ReminderDecision decision = _decisionEngine.decide(
      now: localNow,
      window: window,
      tasks: tasks,
      alreadyNotified: false,
      quietHoursEligible: _isQuietHoursEligible(
        settings.preferences,
        localNow.hour * 60 + localNow.minute,
      ),
    );
    return switch (decision.reason) {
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
  }

  Future<ReminderEvaluationResult> evaluatePass({
    ReminderEvaluationTarget? target,
  }) async {
    reminderDebugTrace(
      'coordinator_evaluation_start',
      fields: <String, Object?>{
        'targetDate': target?.localDateKey,
        'targetWindowId': target?.windowId,
      },
    );
    try {
      final ReminderEvaluationResult result = await _evaluatePass(
        target: target,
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
      return result;
    } catch (error) {
      reminderDebugTrace(
        'coordinator_evaluation_failure',
        fields: <String, Object?>{'errorType': error.runtimeType.toString()},
      );
      rethrow;
    }
  }

  Future<ReminderEvaluationResult> _evaluatePass({
    ReminderEvaluationTarget? target,
  }) async {
    final DateTime sampledInstant = _clock.now();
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
    final List<ReminderEvaluationItem> items = <ReminderEvaluationItem>[];

    for (final ReminderCheckInWindow window in windows) {
      final int minuteOfDay = window.localHour * 60 + window.localMinute;
      final DateTime windowStart;
      final DateTime windowEnd;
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
      if (!sampledUtc.isBefore(windowEnd)) {
        items.add(
          ReminderEvaluationItem(
            outcome: ReminderEvaluationOutcome.outsideGracePeriod,
            window: window,
          ),
        );
        continue;
      }
      dueWindowEndById[window.id] = windowEnd;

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
            retryUntilUtc: dueWindowEndById[window.id],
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
            retryUntilUtc: dueWindowEndById[window.id],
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
    final bool quietHoursEligible = _isQuietHoursEligible(
      settings.preferences,
      localMinute,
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
            retryUntilUtc: dueWindowEndById[window.id],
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
              decisionCode: decision.reason,
            );
        items.add(
          ReminderEvaluationItem(
            outcome: _persistenceOutcome(persisted.outcome),
            window: window,
            record: persisted.record,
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
            safeToRetry: knownNotCommitted,
            retryUntilUtc: knownNotCommitted
                ? dueWindowEndById[window.id]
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

  bool _isQuietHoursEligible(ReminderPreferences preferences, int localMinute) {
    if (!preferences.quietHoursEnabled) return true;
    final int start = preferences.quietHoursStartMinute;
    final int end = preferences.quietHoursEndMinute;
    if (start == end) return true;
    if (start > end) {
      return localMinute >= end && localMinute < start;
    }
    return localMinute < start || localMinute >= end;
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
