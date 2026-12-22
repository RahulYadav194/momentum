import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart'
    hide ReminderCheckInRecord, Task;
import 'package:momentum/features/reminders/application/reminder_evaluation_coordinator.dart';
import 'package:momentum/features/reminders/application/reminder_execution_diagnostics.dart';
import 'package:momentum/features/reminders/application/reminder_work_attempts.dart';
import 'package:momentum/features/reminders/application/reminder_work_scheduler.dart';
import 'package:momentum/features/reminders/data/drift_reminder_execution_diagnostic_store.dart';
import 'package:momentum/features/reminders/data/drift_reminder_repository.dart';
import 'package:momentum/features/reminders/data/drift_reminder_work_attempt_store.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_window.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';

void main() {
  late AppDatabase database;
  late DriftReminderRepository repository;
  late DriftReminderWorkAttemptStore attemptStore;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftReminderRepository(database);
    attemptStore = DriftReminderWorkAttemptStore(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('planner sorts enabled opportunities within a two-date horizon', () {
    final List<ReminderWorkOpportunity> opportunities =
        const ReminderWorkSchedulePlanner().plan(
          nowUtc: DateTime.utc(2026, 12, 6, 8, 50),
          timezone: _FixedTimezone(),
          windows: <ReminderCheckInWindow>[
            ...ReminderCheckInWindow.defaults.reversed,
            const ReminderCheckInWindow(
              id: 'afternoon_progress',
              localHour: 14,
              localMinute: 0,
              purpose: ReminderCheckInPurpose.afternoonProgress,
              isEnabled: false,
            ),
          ],
          alreadyEvaluatedKeys: <String>{},
        );

    expect(opportunities, hasLength(8));
    expect(
      opportunities.map((opportunity) => opportunity.uniqueName).toList(),
      <String>[
        'momentum.reminder.2026-12-06.morning_overview',
        'momentum.reminder.2026-12-06.afternoon_progress',
        'momentum.reminder.2026-12-06.evening_progress',
        'momentum.reminder.2026-12-06.day_wrap_up',
        'momentum.reminder.2026-12-07.morning_overview',
        'momentum.reminder.2026-12-07.afternoon_progress',
        'momentum.reminder.2026-12-07.evening_progress',
        'momentum.reminder.2026-12-07.day_wrap_up',
      ],
    );
  });

  test('planner excludes an opportunity at its half-open grace expiry', () {
    final List<ReminderWorkOpportunity> opportunities =
        const ReminderWorkSchedulePlanner().plan(
          nowUtc: DateTime.utc(2026, 12, 6, 9, 15),
          timezone: _FixedTimezone(),
          windows: ReminderCheckInWindow.defaults,
          alreadyEvaluatedKeys: <String>{},
        );

    expect(
      opportunities.any(
        (ReminderWorkOpportunity opportunity) =>
            opportunity.target.localDateKey == '2026-12-06' &&
            opportunity.target.windowId == 'morning_overview',
      ),
      isFalse,
    );
  });

  test(
    'reconciliation persists a quiet-hours-capped catch-up deadline',
    () async {
      await repository.setRemindersEnabled(true);
      await repository.setQuietHours(
        enabled: true,
        startMinute: 21 * 60,
        endMinute: 7 * 60,
      );
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 17, 50));
      final ReminderWorkScheduler scheduler = ReminderWorkScheduler(
        reminderRepository: repository,
        timezoneResolver: _FixedTimezoneResolver(),
        clock: clock,
        workManager: _FakeWorkManager(),
        scheduleStore: _MemoryScheduleStore(),
        attemptStore: attemptStore,
      );

      await scheduler.reconcile();

      final row =
          await (database.select(database.reminderWorkAttempts)..where(
                (attempt) =>
                    attempt.localDateKey.equals('2026-12-06') &
                    attempt.windowId.equals('evening_progress'),
              ))
              .getSingle();
      expect(
        row.originalExpiryUtcMs,
        DateTime.utc(2026, 12, 6, 18, 15).millisecondsSinceEpoch,
      );
      expect(
        row.catchUpUntilUtcMs,
        DateTime.utc(2026, 12, 6, 21).millisecondsSinceEpoch,
      );
    },
  );

  test(
    'expired opportunities become durable skips during reconciliation',
    () async {
      await repository.setRemindersEnabled(true);
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 16));
      final DriftReminderExecutionDiagnosticStore diagnosticStore =
          DriftReminderExecutionDiagnosticStore(database);
      final ReminderWorkScheduler scheduler = ReminderWorkScheduler(
        reminderRepository: repository,
        timezoneResolver: _FixedTimezoneResolver(),
        clock: clock,
        workManager: _FakeWorkManager(),
        scheduleStore: _MemoryScheduleStore(),
        attemptStore: attemptStore,
        diagnosticStore: diagnosticStore,
      );

      await scheduler.reconcile();

      expect(
        await attemptStore.getOpportunityState(
          localDateKey: '2026-12-06',
          windowId: 'morning_overview',
        ),
        ReminderOpportunityState.expired,
      );
      final List<ReminderExecutionDiagnosticEvent> events =
          await diagnosticStore.getForOpportunity(
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
          );
      expect(
        events.single.type,
        ReminderExecutionDiagnosticType.deliverySkipped,
      );
      expect(events.single.reasonCode, 'catch_up_deadline_elapsed');
    },
  );

  test(
    'refreshes active work input with the persisted catch-up deadline',
    () async {
      await repository.setRemindersEnabled(true);
      final _FakeWorkManager workManager = _FakeWorkManager();
      final ReminderWorkScheduler scheduler = ReminderWorkScheduler(
        reminderRepository: repository,
        timezoneResolver: _FixedTimezoneResolver(),
        clock: _FixedClock(DateTime.utc(2026, 12, 6, 8, 50)),
        workManager: workManager,
        scheduleStore: _MemoryScheduleStore(),
        attemptStore: attemptStore,
      );

      await scheduler.reconcile();
      const String uniqueName = 'momentum.reminder.2026-12-06.morning_overview';
      workManager.registeredInputs[uniqueName]!.remove('catchUpUntilUtcMs');

      await scheduler.reconcile();

      expect(
        workManager.registeredPolicies[uniqueName],
        ReminderWorkConflictPolicy.update,
      );
      expect(
        workManager.registeredInputs[uniqueName]?['catchUpUntilUtcMs'],
        DateTime.utc(2026, 12, 6, 15).millisecondsSinceEpoch,
      );
    },
  );

  test(
    'reconciliation is unique, bounded, and cancels after global disable',
    () async {
      await repository.setRemindersEnabled(true);
      await repository.claimAndRecordDecision(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
        windowMinuteOfDay: 540,
        evaluatedAtUtcMs: DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch,
        decisionCode: ReminderDecisionReason.noPendingTasks,
      );
      final _MemoryScheduleStore store = _MemoryScheduleStore();
      final _FakeWorkManager workManager = _FakeWorkManager();
      workManager.unrelatedJobs.add('unrelated.unique.work');
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 8, 50));
      final ReminderWorkScheduler scheduler = ReminderWorkScheduler(
        reminderRepository: repository,
        timezoneResolver: _FixedTimezoneResolver(),
        clock: clock,
        workManager: workManager,
        scheduleStore: store,
        attemptStore: attemptStore,
      );

      await scheduler.reconcile();
      final int initialRegistrations = workManager.registrations.length;
      await scheduler.reconcile();

      expect(initialRegistrations, 7);
      expect(workManager.registrations, hasLength(initialRegistrations));
      expect(workManager.cancelledNames, isEmpty);
      expect(workManager.cancelledTags, isEmpty);
      expect(
        workManager.registrations.keys,
        isNot(contains('momentum.reminder.2026-12-06.morning_overview')),
      );
      expect(
        workManager.registrations.keys.every(
          (String name) =>
              name.startsWith('momentum.reminder.2026-12-06.') ||
              name.startsWith('momentum.reminder.2026-12-07.'),
        ),
        isTrue,
      );
      final ledgerBefore = await database
          .select(database.reminderCheckInRecords)
          .get();
      final attemptsBefore = await database
          .select(database.reminderWorkAttempts)
          .get();

      await repository.setRemindersEnabled(false);
      await scheduler.reconcile();
      await scheduler.reconcile();

      expect(workManager.cancelledTags, <String>[
        ReminderWorkScheduler.workTag,
        ReminderWorkScheduler.workTag,
      ]);
      expect(workManager.registrations, isEmpty);
      expect(workManager.unrelatedJobs, <String>{'unrelated.unique.work'});
      expect(await store.load(), isEmpty);
      expect(
        await database.select(database.reminderCheckInRecords).get(),
        ledgerBefore,
      );
      expect(
        await database.select(database.reminderWorkAttempts).get(),
        attemptsBefore,
      );

      clock.value = DateTime.utc(2026, 12, 6, 9, 15);
      await repository.setRemindersEnabled(true);
      await scheduler.reconcile();
      expect(workManager.registrations, hasLength(7));
      expect(
        workManager.registrations.keys,
        isNot(contains('momentum.reminder.2026-12-06.morning_overview')),
      );
      expect(
        workManager.registrations.keys.every(
          (String name) => name.startsWith('momentum.reminder.'),
        ),
        isTrue,
      );
    },
  );

  test(
    'changed unprocessed window time replaces the persisted target',
    () async {
      await repository.setRemindersEnabled(true);
      final _FakeWorkManager workManager = _FakeWorkManager();
      final ReminderWorkScheduler scheduler = ReminderWorkScheduler(
        reminderRepository: repository,
        timezoneResolver: _FixedTimezoneResolver(),
        clock: _FixedClock(DateTime.utc(2026, 12, 6, 8, 50)),
        workManager: workManager,
        scheduleStore: _MemoryScheduleStore(),
        attemptStore: attemptStore,
      );

      await scheduler.reconcile();
      final String uniqueName = 'momentum.reminder.2026-12-06.morning_overview';
      final int updatedStart = DateTime.utc(
        2026,
        12,
        6,
        9,
        10,
      ).millisecondsSinceEpoch;
      await repository.updateWindowPreference(
        windowId: 'morning_overview',
        localMinuteOfDay: 550,
      );
      await scheduler.reconcile();

      expect(
        workManager.registeredInputs[uniqueName]?['scheduledStartUtcMs'],
        updatedStart,
      );
      expect(
        workManager.registeredPolicies[uniqueName],
        ReminderWorkConflictPolicy.update,
      );
      final List<ReminderWorkAttempt> attempts = await database
          .select(database.reminderWorkAttempts)
          .get();
      expect(
        attempts
            .singleWhere(
              (attempt) =>
                  attempt.localDateKey == '2026-12-06' &&
                  attempt.windowId == 'morning_overview',
            )
            .scheduledStartUtcMs,
        updatedStart,
      );
    },
  );

  test('timezone date changes replace stale future work', () async {
    await repository.setRemindersEnabled(true);
    final _MutableTimezoneResolver timezoneResolver = _MutableTimezoneResolver(
      _FixedTimezone(),
    );
    final _FakeWorkManager workManager = _FakeWorkManager();
    final ReminderWorkScheduler scheduler = ReminderWorkScheduler(
      reminderRepository: repository,
      timezoneResolver: timezoneResolver,
      clock: _FixedClock(DateTime.utc(2026, 12, 6, 8, 50)),
      workManager: workManager,
      scheduleStore: _MemoryScheduleStore(),
      attemptStore: attemptStore,
    );

    await scheduler.reconcile();
    expect(
      workManager.registrations.keys.any(
        (String name) => name.startsWith('momentum.reminder.2026-12-06.'),
      ),
      isTrue,
    );

    timezoneResolver.timezone = _FixedTimezone(dayOffset: 1);
    await scheduler.reconcile();

    expect(
      workManager.registrations.keys.every(
        (String name) =>
            name.startsWith('momentum.reminder.2026-12-07.') ||
            name.startsWith('momentum.reminder.2026-12-08.'),
      ),
      isTrue,
    );
    expect(
      workManager.cancelledNames.any(
        (String name) => name.startsWith('momentum.reminder.2026-12-06.'),
      ),
      isTrue,
    );
  });

  test('global opt-out reconciliation preserves its running worker', () async {
    await repository.setRemindersEnabled(true);
    final _MemoryScheduleStore store = _MemoryScheduleStore();
    final _FakeWorkManager workManager = _FakeWorkManager();
    workManager.unrelatedJobs.add('unrelated.unique.work');
    final ReminderWorkScheduler scheduler = ReminderWorkScheduler(
      reminderRepository: repository,
      timezoneResolver: _FixedTimezoneResolver(),
      clock: _FixedClock(DateTime.utc(2026, 12, 6, 8, 50)),
      workManager: workManager,
      scheduleStore: store,
      attemptStore: attemptStore,
    );

    await scheduler.reconcile();
    final String runningName = 'momentum.reminder.2026-12-06.morning_overview';
    final Set<String> scheduledNames = workManager.registrations.keys.toSet();
    workManager.registrations[runningName] = const ReminderWorkInfo(
      state: ReminderWorkState.running,
    );

    await repository.setRemindersEnabled(false);
    await scheduler.reconcile(runningUniqueName: runningName);

    expect(
      workManager.cancelledNames.toSet(),
      scheduledNames.difference(<String>{runningName}),
    );
    expect(workManager.cancelledTags, isEmpty);
    expect(workManager.registrations.keys, <String>{runningName});
    expect(
      workManager.registrations[runningName]?.state,
      ReminderWorkState.running,
    );
    expect(workManager.unrelatedJobs, <String>{'unrelated.unique.work'});
    expect(await store.load(), isEmpty);
  });
}

class _MemoryScheduleStore implements ReminderWorkScheduleStore {
  Map<String, int> values = <String, int>{};

  @override
  Future<Map<String, int>> load() async => Map<String, int>.of(values);

  @override
  Future<void> save(Map<String, int> schedule) async {
    values = Map<String, int>.of(schedule);
  }
}

class _FakeWorkManager implements ReminderWorkManager {
  final Map<String, ReminderWorkInfo> registrations =
      <String, ReminderWorkInfo>{};
  final List<String> cancelledNames = <String>[];
  final List<String> cancelledTags = <String>[];
  final Set<String> unrelatedJobs = <String>{};
  final Map<String, Map<String, Object>> registeredInputs =
      <String, Map<String, Object>>{};
  final Map<String, ReminderWorkConflictPolicy> registeredPolicies =
      <String, ReminderWorkConflictPolicy>{};

  @override
  Future<ReminderWorkInfo?> getWorkInfo(String uniqueName) async =>
      registrations[uniqueName];

  @override
  Future<void> registerOneOffTask({
    required String uniqueName,
    required String taskName,
    required Map<String, Object> inputData,
    required Duration initialDelay,
    required ReminderWorkConflictPolicy conflictPolicy,
    required String tag,
  }) async {
    registeredInputs[uniqueName] = Map<String, Object>.of(inputData);
    registeredPolicies[uniqueName] = conflictPolicy;
    registrations[uniqueName] = const ReminderWorkInfo(
      state: ReminderWorkState.scheduled,
    );
  }

  @override
  Future<void> cancelByUniqueName(String uniqueName) async {
    cancelledNames.add(uniqueName);
    registrations.remove(uniqueName);
  }

  @override
  Future<void> cancelByTag(String tag) async {
    cancelledTags.add(tag);
    registrations.clear();
  }
}

class _FixedClock implements ReminderEvaluationClock {
  _FixedClock(this.value);

  DateTime value;

  @override
  DateTime now() => value;
}

class _FixedTimezoneResolver implements IanaTimezoneResolver {
  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async => _FixedTimezone();
}

class _MutableTimezoneResolver implements IanaTimezoneResolver {
  _MutableTimezoneResolver(this.timezone);

  IanaReminderTimezoneSnapshot timezone;

  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async => timezone;
}

class _FixedTimezone implements IanaReminderTimezoneSnapshot {
  _FixedTimezone({this.dayOffset = 0});

  final int dayOffset;

  @override
  String get identifier => 'Etc/UTC';

  @override
  DateTime localDateTimeAt(DateTime instant) =>
      instant.toUtc().add(Duration(days: dayOffset));

  @override
  DateTime resolveLocalStart({
    required DateTime civilDate,
    required int minuteOfDay,
  }) => DateTime.utc(
    civilDate.year,
    civilDate.month,
    civilDate.day,
    minuteOfDay ~/ 60,
    minuteOfDay % 60,
  );
}
