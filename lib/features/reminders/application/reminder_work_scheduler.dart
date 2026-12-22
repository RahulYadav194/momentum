import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reminder_catch_up_policy.dart';
import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_check_in_window.dart';
import '../domain/reminder_evaluation_target.dart';
import '../domain/reminder_preferences.dart';
import '../domain/reminder_repository.dart';
import 'reminder_debug_trace.dart';
import 'reminder_evaluation_coordinator.dart';
import 'reminder_execution_diagnostics.dart';
import 'reminder_work_attempts.dart';

abstract interface class ReminderWorkReconciler {
  Future<void> reconcile({String? runningUniqueName});
}

enum ReminderWorkState { scheduled, running, finished }

class ReminderWorkInfo {
  const ReminderWorkInfo({required this.state});

  final ReminderWorkState state;
}

enum ReminderWorkConflictPolicy { keep, update }

abstract interface class ReminderWorkManager {
  Future<ReminderWorkInfo?> getWorkInfo(String uniqueName);

  Future<void> registerOneOffTask({
    required String uniqueName,
    required String taskName,
    required Map<String, Object> inputData,
    required Duration initialDelay,
    required ReminderWorkConflictPolicy conflictPolicy,
    required String tag,
  });

  Future<void> cancelByUniqueName(String uniqueName);
  Future<void> cancelByTag(String tag);
}

abstract interface class ReminderWorkScheduleStore {
  Future<Map<String, int>> load();
  Future<void> save(Map<String, int> schedule);
}

class SharedPreferencesReminderWorkScheduleStore
    implements ReminderWorkScheduleStore {
  SharedPreferencesReminderWorkScheduleStore(this._preferences);

  static const String storageKey = 'reminders.work_schedule.v1';

  final SharedPreferences _preferences;

  @override
  Future<Map<String, int>> load() async {
    final String? encoded = _preferences.getString(storageKey);
    if (encoded == null) {
      return <String, int>{};
    }

    final Object? decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Stored reminder work schedule is invalid.');
    }
    final Map<String, int> schedule = <String, int>{};
    for (final MapEntry<String, dynamic> entry in decoded.entries) {
      if (entry.value is! int) {
        throw FormatException(
          'Stored reminder work schedule has an invalid time for '
          '${entry.key}.',
        );
      }
      schedule[entry.key] = entry.value as int;
    }
    return schedule;
  }

  @override
  Future<void> save(Map<String, int> schedule) async {
    final bool saved = await _preferences.setString(
      storageKey,
      jsonEncode(schedule),
    );
    if (!saved) {
      throw StateError('The reminder work schedule could not be saved.');
    }
  }
}

class ReminderWorkOpportunity {
  const ReminderWorkOpportunity({
    required this.target,
    required this.windowMinuteOfDay,
    required this.startUtc,
    required this.expiryUtc,
    required this.catchUpUntilUtc,
  });

  final ReminderEvaluationTarget target;
  final int windowMinuteOfDay;
  final DateTime startUtc;
  final DateTime expiryUtc;
  final DateTime catchUpUntilUtc;

  String get uniqueName =>
      'momentum.reminder.${target.localDateKey}.${target.windowId}';
}

class ReminderWorkSchedulePlanner {
  const ReminderWorkSchedulePlanner();

  static const int horizonLocalDates = 2;

  List<ReminderWorkOpportunity> plan({
    required DateTime nowUtc,
    required IanaReminderTimezoneSnapshot timezone,
    required List<ReminderCheckInWindow> windows,
    required Set<String> alreadyEvaluatedKeys,
    ReminderPreferences? preferences,
    bool includeExpired = false,
  }) {
    final DateTime localNow = timezone.localDateTimeAt(nowUtc.toUtc());
    final DateTime firstCivilDate = DateTime.utc(
      localNow.year,
      localNow.month,
      localNow.day,
    );
    final List<ReminderCheckInWindow> orderedWindows =
        List<ReminderCheckInWindow>.of(windows)..sort(
          (ReminderCheckInWindow first, ReminderCheckInWindow second) =>
              (first.localHour * 60 + first.localMinute).compareTo(
                second.localHour * 60 + second.localMinute,
              ),
        );
    final List<ReminderWorkOpportunity> opportunities =
        <ReminderWorkOpportunity>[];

    for (int dayOffset = 0; dayOffset < horizonLocalDates; dayOffset++) {
      final DateTime civilDate = DateTime.utc(
        firstCivilDate.year,
        firstCivilDate.month,
        firstCivilDate.day + dayOffset,
      );
      final String localDateKey = ReminderEvaluationTarget.dateKeyFor(
        civilDate,
      );
      for (final ReminderCheckInWindow window in orderedWindows) {
        if (!window.isEnabled) {
          continue;
        }
        final String evaluationKey = '$localDateKey|${window.id}';
        if (alreadyEvaluatedKeys.contains(evaluationKey)) {
          continue;
        }
        final int minuteOfDay = window.localHour * 60 + window.localMinute;
        final DateTime startUtc = timezone
            .resolveLocalStart(civilDate: civilDate, minuteOfDay: minuteOfDay)
            .toUtc();
        final DateTime expiryUtc = startUtc.add(
          ReminderEvaluationCoordinator.gracePeriod,
        );
        final DateTime catchUpUntilUtc = preferences == null
            ? expiryUtc
            : ReminderCatchUpPolicy.deadline(
                scheduledStartUtc: startUtc,
                preferences: preferences,
                localDateTimeAt: timezone.localDateTimeAt,
                resolveLocalStart: timezone.resolveLocalStart,
              );
        final DateTime deliveryDeadline = catchUpUntilUtc.isAfter(expiryUtc)
            ? catchUpUntilUtc
            : expiryUtc;
        if (!includeExpired && !nowUtc.toUtc().isBefore(deliveryDeadline)) {
          continue;
        }
        opportunities.add(
          ReminderWorkOpportunity(
            target: ReminderEvaluationTarget(
              localDateKey: localDateKey,
              windowId: window.id,
              scheduledStartUtcMs: startUtc.millisecondsSinceEpoch,
              originalExpiryUtcMs: expiryUtc.millisecondsSinceEpoch,
              catchUpUntilUtcMs: catchUpUntilUtc.millisecondsSinceEpoch,
            ),
            windowMinuteOfDay: minuteOfDay,
            startUtc: startUtc,
            expiryUtc: expiryUtc,
            catchUpUntilUtc: catchUpUntilUtc,
          ),
        );
      }
    }

    opportunities.sort(
      (ReminderWorkOpportunity first, ReminderWorkOpportunity second) =>
          first.startUtc.compareTo(second.startUtc),
    );
    return opportunities;
  }
}

class ReminderWorkScheduler implements ReminderWorkReconciler {
  ReminderWorkScheduler({
    required ReminderRepository reminderRepository,
    required IanaTimezoneResolver timezoneResolver,
    required ReminderEvaluationClock clock,
    required ReminderWorkManager workManager,
    required ReminderWorkScheduleStore scheduleStore,
    required ReminderWorkAttemptStore attemptStore,
    ReminderExecutionDiagnosticStore? diagnosticStore,
    ReminderWorkSchedulePlanner planner = const ReminderWorkSchedulePlanner(),
  }) : _reminderRepository = reminderRepository,
       _timezoneResolver = timezoneResolver,
       _clock = clock,
       _workManager = workManager,
       _scheduleStore = scheduleStore,
       _attemptStore = attemptStore,
       _diagnosticStore =
           diagnosticStore ?? const NoOpReminderExecutionDiagnosticStore(),
       _planner = planner;

  static const String workTaskName = 'momentum.reminder.evaluate.v1';
  static const String workTag = 'momentum.reminder.evaluation';

  final ReminderRepository _reminderRepository;
  final IanaTimezoneResolver _timezoneResolver;
  final ReminderEvaluationClock _clock;
  final ReminderWorkManager _workManager;
  final ReminderWorkScheduleStore _scheduleStore;
  final ReminderWorkAttemptStore _attemptStore;
  final ReminderExecutionDiagnosticStore _diagnosticStore;
  final ReminderWorkSchedulePlanner _planner;
  Future<void> _reconcileTail = Future<void>.value();

  @override
  Future<void> reconcile({String? runningUniqueName}) {
    final Completer<void> completer = Completer<void>();
    _reconcileTail = _reconcileTail.then((_) async {
      try {
        await _reconcileOnce(runningUniqueName: runningUniqueName);
        completer.complete();
      } catch (error, stackTrace) {
        reminderDebugTrace(
          'reconciliation_failure',
          fields: <String, Object?>{
            'errorType': error.runtimeType.toString(),
            'runningUniqueName': runningUniqueName,
          },
        );
        reminderDebugTrace(
          'reconciliation_end',
          fields: <String, Object?>{
            'success': false,
            'runningUniqueName': runningUniqueName,
            'errorType': error.runtimeType.toString(),
          },
        );
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> _reconcileOnce({String? runningUniqueName}) async {
    reminderDebugTrace(
      'reconciliation_begin',
      fields: <String, Object?>{'runningUniqueName': runningUniqueName},
    );
    final Map<String, int> previousSchedule = await _scheduleStore.load();
    final ReminderSettingsSnapshot settings = await _reminderRepository
        .getSettingsSnapshot();
    int cancellationOperations = 0;
    int enqueueOperations = 0;
    int preservedJobs = 0;
    reminderDebugTrace(
      'reconciliation_start',
      fields: <String, Object?>{
        'remindersEnabled': settings.preferences.remindersEnabled,
        'enabledWindowCount': settings.windows
            .where((ReminderCheckInWindow window) => window.isEnabled)
            .length,
        'previousScheduleCount': previousSchedule.length,
        'runningUniqueName': runningUniqueName,
      },
    );

    if (!settings.preferences.remindersEnabled) {
      if (runningUniqueName == null) {
        for (final String uniqueName in previousSchedule.keys) {
          reminderDebugTrace(
            'work_cancel',
            fields: <String, Object?>{
              'reason': 'global_opt_out',
              'kind': 'unique_name',
              'uniqueName': uniqueName,
            },
          );
        }
        reminderDebugTrace(
          'work_cancel',
          fields: <String, Object?>{
            'reason': 'global_opt_out',
            'kind': 'tag',
            'tag': workTag,
          },
        );
        await _workManager.cancelByTag(workTag);
        for (final MapEntry<String, int> entry in previousSchedule.entries) {
          await _recordCancellation(
            entry.key,
            scheduledStartUtcMs: entry.value,
            reasonCode: 'global_opt_out',
          );
        }
        cancellationOperations++;
      } else {
        for (final String uniqueName in previousSchedule.keys) {
          if (uniqueName != runningUniqueName) {
            reminderDebugTrace(
              'work_cancel',
              fields: <String, Object?>{
                'reason': 'global_opt_out',
                'kind': 'unique_name',
                'uniqueName': uniqueName,
              },
            );
            await _workManager.cancelByUniqueName(uniqueName);
            await _recordCancellation(
              uniqueName,
              scheduledStartUtcMs: previousSchedule[uniqueName],
              reasonCode: 'global_opt_out',
            );
            cancellationOperations++;
          }
        }
        reminderDebugTrace(
          'work_preserved',
          fields: <String, Object?>{
            'reason': 'currently_running_worker',
            'uniqueName': runningUniqueName,
          },
        );
      }
      await _scheduleStore.save(<String, int>{});
      reminderDebugTrace(
        'reconciliation_end',
        fields: <String, Object?>{
          'remindersEnabled': false,
          'scheduledCount': 0,
          'cancelOperations': cancellationOperations,
          'enqueueOperations': enqueueOperations,
          'preservedJobs': preservedJobs,
        },
      );
      return;
    }

    final DateTime nowUtc = _clock.now().toUtc();
    final IanaReminderTimezoneSnapshot timezone = await _timezoneResolver
        .resolve();
    final DateTime localNow = timezone.localDateTimeAt(nowUtc);
    final DateTime firstCivilDate = DateTime.utc(
      localNow.year,
      localNow.month,
      localNow.day,
    );
    final Set<String> alreadyEvaluatedKeys = <String>{};

    for (
      int dayOffset = 0;
      dayOffset < ReminderWorkSchedulePlanner.horizonLocalDates;
      dayOffset++
    ) {
      final DateTime civilDate = DateTime.utc(
        firstCivilDate.year,
        firstCivilDate.month,
        firstCivilDate.day + dayOffset,
      );
      final String localDateKey = ReminderEvaluationTarget.dateKeyFor(
        civilDate,
      );
      for (final ReminderCheckInWindow window in settings.windows) {
        if (!window.isEnabled) {
          continue;
        }
        final ReminderCheckInRecord? record = await _reminderRepository
            .getCheckInRecord(localDateKey: localDateKey, windowId: window.id);
        if (record != null &&
            !(record.state == ReminderCheckInState.ready &&
                record.decisionCode == null &&
                record.attemptCount == 0)) {
          alreadyEvaluatedKeys.add('$localDateKey|${window.id}');
        }
        final ReminderOpportunityState? opportunityState = await _attemptStore
            .getOpportunityState(
              localDateKey: localDateKey,
              windowId: window.id,
            );
        if (opportunityState == ReminderOpportunityState.platformAccepted ||
            opportunityState == ReminderOpportunityState.submissionFailed ||
            opportunityState == ReminderOpportunityState.outcomeUnknown ||
            opportunityState == ReminderOpportunityState.permanentlySkipped ||
            opportunityState == ReminderOpportunityState.expired ||
            opportunityState == ReminderOpportunityState.superseded) {
          alreadyEvaluatedKeys.add('$localDateKey|${window.id}');
        }
      }
    }

    final List<ReminderWorkOpportunity> proposedOpportunities = _planner.plan(
      nowUtc: nowUtc,
      timezone: timezone,
      windows: settings.windows,
      alreadyEvaluatedKeys: alreadyEvaluatedKeys,
      preferences: settings.preferences,
      includeExpired: true,
    );
    final List<ReminderWorkOpportunity> opportunities =
        <ReminderWorkOpportunity>[];
    for (final ReminderWorkOpportunity proposed in proposedOpportunities) {
      final ReminderWorkAttemptTarget prepared = await _attemptStore
          .prepareTarget(
            localDateKey: proposed.target.localDateKey,
            windowId: proposed.target.windowId,
            scheduledStartUtcMs: proposed.startUtc.millisecondsSinceEpoch,
            originalExpiryUtcMs: proposed.expiryUtc.millisecondsSinceEpoch,
            catchUpUntilUtcMs: proposed.catchUpUntilUtc.millisecondsSinceEpoch,
            nowUtcMs: nowUtc.millisecondsSinceEpoch,
          );
      final int effectiveDeadlineUtcMs = prepared.effectiveCatchUpUntilUtcMs;
      final ReminderWorkOpportunity preparedOpportunity =
          ReminderWorkOpportunity(
            target: ReminderEvaluationTarget(
              localDateKey: prepared.localDateKey,
              windowId: prepared.windowId,
              scheduledStartUtcMs: prepared.scheduledStartUtcMs,
              originalExpiryUtcMs: prepared.originalExpiryUtcMs,
              catchUpUntilUtcMs: prepared.catchUpUntilUtcMs,
            ),
            windowMinuteOfDay: proposed.windowMinuteOfDay,
            startUtc: DateTime.fromMillisecondsSinceEpoch(
              prepared.scheduledStartUtcMs,
              isUtc: true,
            ),
            expiryUtc: DateTime.fromMillisecondsSinceEpoch(
              prepared.originalExpiryUtcMs,
              isUtc: true,
            ),
            catchUpUntilUtc: DateTime.fromMillisecondsSinceEpoch(
              prepared.catchUpUntilUtcMs ?? prepared.originalExpiryUtcMs,
              isUtc: true,
            ),
          );
      if (nowUtc.millisecondsSinceEpoch >= effectiveDeadlineUtcMs) {
        final ReminderWorkAttemptReservation reservation = await _attemptStore
            .reserveExecution(
              target: prepared,
              nowUtcMs: nowUtc.millisecondsSinceEpoch,
            );
        if (reservation.status ==
            ReminderWorkAttemptReservationStatus.expired) {
          await _recordScheduleEvent(
            preparedOpportunity,
            ReminderExecutionDiagnosticType.deliverySkipped,
            outcomeCode: 'expired',
            reasonCode: 'catch_up_deadline_elapsed',
          );
        }
        continue;
      }
      opportunities.add(preparedOpportunity);
    }
    final Map<String, int> desiredSchedule = <String, int>{
      for (final ReminderWorkOpportunity opportunity in opportunities)
        opportunity.uniqueName: opportunity.startUtc.millisecondsSinceEpoch,
    };

    for (final String oldName in previousSchedule.keys) {
      if (!desiredSchedule.containsKey(oldName) &&
          oldName != runningUniqueName) {
        reminderDebugTrace(
          'work_cancel',
          fields: <String, Object?>{
            'reason': 'not_in_desired_schedule',
            'kind': 'unique_name',
            'uniqueName': oldName,
          },
        );
        await _workManager.cancelByUniqueName(oldName);
        await _recordCancellation(
          oldName,
          scheduledStartUtcMs: previousSchedule[oldName],
          reasonCode: 'not_in_desired_schedule',
        );
        cancellationOperations++;
      }
    }

    for (final ReminderWorkOpportunity opportunity in opportunities) {
      final int resolvedStartUtcMs =
          opportunity.startUtc.millisecondsSinceEpoch;
      final int? previousStartUtcMs = previousSchedule[opportunity.uniqueName];
      final ReminderWorkInfo? workInfo = await _workManager.getWorkInfo(
        opportunity.uniqueName,
      );
      final bool existingWorkIsActive =
          workInfo?.state == ReminderWorkState.scheduled ||
          workInfo?.state == ReminderWorkState.running;
      if (workInfo != null &&
          existingWorkIsActive &&
          previousStartUtcMs == resolvedStartUtcMs &&
          workInfo.state == ReminderWorkState.running &&
          opportunity.uniqueName == runningUniqueName) {
        preservedJobs++;
        await _recordScheduleEvent(
          opportunity,
          ReminderExecutionDiagnosticType.workScheduled,
          outcomeCode: 'preserved',
          reasonCode: workInfo.state.name,
        );
        reminderDebugTrace(
          'work_preserved',
          fields: <String, Object?>{
            'uniqueName': opportunity.uniqueName,
            'state': workInfo.state.name,
            'scheduledStartUnchanged': true,
          },
        );
        continue;
      }

      final Duration untilStart = opportunity.startUtc.difference(nowUtc);
      final ReminderWorkConflictPolicy conflictPolicy = existingWorkIsActive
          ? ReminderWorkConflictPolicy.update
          : ReminderWorkConflictPolicy.keep;
      reminderDebugTrace(
        'work_enqueue',
        fields: <String, Object?>{
          'uniqueName': opportunity.uniqueName,
          'existingState': workInfo?.state.name,
          'conflictPolicy': conflictPolicy.name,
          'initialDelayMs': untilStart.isNegative
              ? 0
              : untilStart.inMilliseconds,
        },
      );
      try {
        await _workManager.registerOneOffTask(
          uniqueName: opportunity.uniqueName,
          taskName: workTaskName,
          inputData: <String, Object>{
            'localDateKey': opportunity.target.localDateKey,
            'windowId': opportunity.target.windowId,
            'scheduledStartUtcMs': opportunity.startUtc.millisecondsSinceEpoch,
            'originalExpiryUtcMs': opportunity.expiryUtc.millisecondsSinceEpoch,
            'catchUpUntilUtcMs':
                opportunity.catchUpUntilUtc.millisecondsSinceEpoch,
          },
          initialDelay: untilStart.isNegative ? Duration.zero : untilStart,
          conflictPolicy: conflictPolicy,
          tag: workTag,
        );
      } catch (error) {
        await _recordScheduleEvent(
          opportunity,
          ReminderExecutionDiagnosticType.workScheduleFailed,
          outcomeCode: 'failed',
          reasonCode: conflictPolicy.name,
          errorType: error.runtimeType.toString(),
        );
        rethrow;
      }
      await _recordScheduleEvent(
        opportunity,
        ReminderExecutionDiagnosticType.workScheduled,
        outcomeCode: 'enqueued',
        reasonCode: conflictPolicy.name,
      );
      enqueueOperations++;
    }

    await _scheduleStore.save(desiredSchedule);
    reminderDebugTrace(
      'reconciliation_end',
      fields: <String, Object?>{
        'remindersEnabled': true,
        'scheduledCount': desiredSchedule.length,
        'cancelOperations': cancellationOperations,
        'enqueueOperations': enqueueOperations,
        'preservedJobs': preservedJobs,
      },
    );
  }

  Future<void> _recordScheduleEvent(
    ReminderWorkOpportunity opportunity,
    ReminderExecutionDiagnosticType type, {
    required String outcomeCode,
    required String reasonCode,
    String? errorType,
  }) async {
    if (_diagnosticStore is NoOpReminderExecutionDiagnosticStore) return;
    await recordReminderExecutionDiagnosticSafely(
      _diagnosticStore,
      ReminderExecutionDiagnosticEvent(
        type: type,
        opportunityKey: opportunity.uniqueName,
        occurredAtUtc: _clock.now().toUtc(),
        localDateKey: opportunity.target.localDateKey,
        windowId: opportunity.target.windowId,
        scheduledStartUtcMs: opportunity.startUtc.millisecondsSinceEpoch,
        originalExpiryUtcMs: opportunity.expiryUtc.millisecondsSinceEpoch,
        catchUpUntilUtcMs: opportunity.catchUpUntilUtc.millisecondsSinceEpoch,
        outcomeCode: outcomeCode,
        reasonCode: reasonCode,
        errorType: errorType,
      ),
    );
  }

  Future<void> _recordCancellation(
    String uniqueName, {
    required int? scheduledStartUtcMs,
    required String reasonCode,
  }) async {
    if (_diagnosticStore is NoOpReminderExecutionDiagnosticStore) return;
    final List<String> parts = uniqueName.split('.');
    if (parts.length != 4 || parts[0] != 'momentum' || parts[1] != 'reminder') {
      return;
    }
    await recordReminderExecutionDiagnosticSafely(
      _diagnosticStore,
      ReminderExecutionDiagnosticEvent(
        type: ReminderExecutionDiagnosticType.workCancelled,
        opportunityKey: uniqueName,
        occurredAtUtc: _clock.now().toUtc(),
        localDateKey: parts[2],
        windowId: parts[3],
        scheduledStartUtcMs: scheduledStartUtcMs,
        outcomeCode: 'cancel_api_completed',
        reasonCode: reasonCode,
      ),
    );
  }
}
