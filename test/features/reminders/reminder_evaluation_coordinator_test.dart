import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart' hide Task;
import 'package:momentum/features/reminders/application/reminder_evaluation_coordinator.dart';
import 'package:momentum/features/reminders/application/reminder_evaluation_result.dart';
import 'package:momentum/features/reminders/data/drift_reminder_repository.dart';
import 'package:momentum/features/reminders/data/iana_timezone_resolver.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_record.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_window.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';
import 'package:momentum/features/reminders/domain/reminder_evaluation_target.dart';
import 'package:momentum/features/reminders/domain/reminder_preferences.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../helpers/fake_task_repository.dart';

void main() {
  late AppDatabase database;
  late DriftReminderRepository reminderRepository;
  late FakeTaskRepository taskRepository;
  late _FixedClock clock;
  late ReminderEvaluationCoordinator coordinator;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    reminderRepository = DriftReminderRepository(database);
    taskRepository = FakeTaskRepository();
  });

  tearDown(() async {
    await database.close();
  });

  ReminderEvaluationCoordinator buildCoordinator({required DateTime now}) {
    clock = _FixedClock(
      DateTime.utc(now.year, now.month, now.day, now.hour, now.minute),
    );
    coordinator = ReminderEvaluationCoordinator(
      reminderRepository: reminderRepository,
      taskRepository: taskRepository,
      clock: clock,
      timezoneResolver: _FixedTimezoneResolver(
        timezone: _FixedTimezone(identifier: 'Europe/London', localNow: now),
      ),
    );
    return coordinator;
  }

  test(
    'global disabled returns a distinct result without a ledger record',
    () async {
      final ReminderEvaluationCoordinator subject = buildCoordinator(
        now: DateTime(2026, 12, 6, 9, 5),
      );

      final result = await subject.evaluatePass();

      expect(
        result.items.single.outcome,
        ReminderEvaluationOutcome.globalDisabled,
      );
      expect(
        await database.select(database.reminderCheckInRecords).get(),
        isEmpty,
      );
    },
  );

  test(
    'next foreground window respects global and individual enablement',
    () async {
      final ReminderEvaluationCoordinator subject = buildCoordinator(
        now: DateTime(2026, 12, 6, 8, 50),
      );

      expect(await subject.nextWindowStart(), isNull);
      await reminderRepository.setRemindersEnabled(true);
      for (final window in ReminderCheckInWindow.defaults) {
        await reminderRepository.updateWindowPreference(
          windowId: window.id,
          enabled: false,
        );
      }
      expect(await subject.nextWindowStart(), isNull);

      await reminderRepository.updateWindowPreference(
        windowId: 'morning_overview',
        enabled: true,
      );
      expect(await subject.nextWindowStart(), DateTime.utc(2026, 12, 6, 9));
    },
  );

  test('eligible due window persists an eligible evaluation', () async {
    await reminderRepository.setRemindersEnabled(true);
    taskRepository = FakeTaskRepository(
      tasks: <Task>[
        Task(
          id: 'planned-today',
          title: 'planned-today',
          status: TaskStatus.pending,
          priority: TaskPriority.medium,
          plannedDate: DateTime(2026, 12, 6),
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ],
    );
    final ReminderEvaluationCoordinator subject = buildCoordinator(
      now: DateTime(2026, 12, 6, 9, 5),
    );

    final result = await subject.evaluatePass();

    final item = result.items.firstWhere(
      (item) => item.window?.id == 'morning_overview',
    );
    expect(item.outcome, ReminderEvaluationOutcome.evaluated);
    expect(item.record, isNotNull);
    expect(item.record!.decisionCode, ReminderDecisionReason.eligible);
    expect(item.record!.state, ReminderCheckInState.ready);

    final duplicate = await subject.evaluatePass();
    expect(
      duplicate.items.any(
        (item) =>
            item.window?.id == 'morning_overview' &&
            item.outcome == ReminderEvaluationOutcome.duplicate,
      ),
      isTrue,
    );
    expect(duplicate.hasError, isFalse);
  });

  test('late target remains evaluable before its catch-up deadline', () async {
    await reminderRepository.setRemindersEnabled(true);
    taskRepository = FakeTaskRepository(
      tasks: <Task>[
        Task(
          id: 'unplanned-pending',
          title: 'unplanned-pending',
          status: TaskStatus.pending,
          priority: TaskPriority.medium,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ],
    );
    final ReminderEvaluationCoordinator subject = buildCoordinator(
      now: DateTime(2026, 12, 6, 9, 20),
    );

    final result = await subject.evaluatePass(
      target: ReminderEvaluationTarget(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
        scheduledStartUtcMs: DateTime.utc(
          2026,
          12,
          6,
          9,
        ).millisecondsSinceEpoch,
        originalExpiryUtcMs: DateTime.utc(
          2026,
          12,
          6,
          9,
          15,
        ).millisecondsSinceEpoch,
        catchUpUntilUtcMs: DateTime.utc(2026, 12, 6, 15).millisecondsSinceEpoch,
      ),
    );

    final ReminderEvaluationItem item = result.items.single;
    expect(item.outcome, ReminderEvaluationOutcome.evaluated);
    expect(item.record?.decisionCode, ReminderDecisionReason.eligible);
    expect(
      item.record?.opportunityExpiryUtcMs,
      DateTime.utc(2026, 12, 6, 9, 15).millisecondsSinceEpoch,
    );
    expect(
      item.record?.catchUpUntilUtcMs,
      DateTime.utc(2026, 12, 6, 15).millisecondsSinceEpoch,
    );
  });

  test(
    'window exactly at grace expiry is outside grace and not claimed',
    () async {
      await reminderRepository.setRemindersEnabled(true);
      final ReminderEvaluationCoordinator subject = buildCoordinator(
        now: DateTime(2026, 12, 6, 9, 15),
      );

      final result = await subject.evaluatePass();

      expect(
        result.items.any(
          (item) =>
              item.window?.id == 'morning_overview' &&
              item.outcome == ReminderEvaluationOutcome.outsideGracePeriod,
        ),
        isTrue,
      );
      expect(
        await database.select(database.reminderCheckInRecords).get(),
        isEmpty,
      );
    },
  );

  test('quiet hours cross midnight and suppress eligible tasks', () async {
    await reminderRepository.setRemindersEnabled(true);
    await reminderRepository.setQuietHours(
      enabled: true,
      startMinute: 1320,
      endMinute: 480,
    );
    taskRepository = FakeTaskRepository(
      tasks: <Task>[
        Task(
          id: 'planned-today',
          title: 'planned-today',
          status: TaskStatus.pending,
          priority: TaskPriority.medium,
          plannedDate: DateTime(2026, 12, 6),
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ],
    );
    final ReminderEvaluationCoordinator subject = buildCoordinator(
      now: DateTime(2026, 12, 6, 22, 5),
    );

    final result = await subject.evaluatePass();

    final item = result.items.firstWhere(
      (item) => item.window?.id == 'day_wrap_up',
    );
    expect(item.record!.decisionCode, ReminderDecisionReason.quietHours);
  });

  test('individually disabled due window persists suppression', () async {
    await reminderRepository.setRemindersEnabled(true);
    await reminderRepository.updateWindowPreference(
      windowId: 'morning_overview',
      enabled: false,
    );
    final ReminderEvaluationCoordinator subject = buildCoordinator(
      now: DateTime(2026, 12, 6, 9, 5),
    );

    final result = await subject.evaluatePass();

    final item = result.items.firstWhere(
      (item) => item.window?.id == 'morning_overview',
    );
    expect(item.record, isNotNull);
    expect(item.record!.decisionCode, ReminderDecisionReason.windowDisabled);
  });

  test(
    'settings failure during an active opportunity is unresolved and non-retryable',
    () async {
      final _TransientSettingsRepository transientRepository =
          _TransientSettingsRepository(database);
      await transientRepository.setRemindersEnabled(true);
      transientRepository.settingsFailuresRemaining = 1;
      reminderRepository = transientRepository;
      final ReminderEvaluationCoordinator subject = buildCoordinator(
        now: DateTime(2026, 12, 6, 9, 5),
      );

      final ReminderEvaluationResult result = await subject.evaluatePass();
      final ReminderEvaluationItem item = result.items.single;

      expect(item.outcome, ReminderEvaluationOutcome.unresolved);
      expect(item.safeToRetry, isFalse);
      expect(item.retryUntilUtc, isNull);
      expect(item.error, isNotNull);
      expect(result.hasError, isTrue);
      expect(
        await database.select(database.reminderCheckInRecords).get(),
        isEmpty,
      );
    },
  );

  test(
    'retry reloads settings and task snapshot after a safe failure',
    () async {
      await reminderRepository.setRemindersEnabled(true);
      taskRepository = _FailOnceTaskRepository(
        tasks: <Task>[
          Task(
            id: 'planned-today',
            title: 'planned-today',
            status: TaskStatus.pending,
            priority: TaskPriority.medium,
            plannedDate: DateTime(2026, 12, 6),
            createdAt: DateTime(2026, 1, 1),
            updatedAt: DateTime(2026, 1, 1),
          ),
        ],
      );
      final ReminderEvaluationCoordinator firstPass = buildCoordinator(
        now: DateTime(2026, 12, 6, 9, 5),
      );

      final ReminderEvaluationResult failed = await firstPass.evaluatePass();
      final ReminderEvaluationItem firstItem = failed.items.firstWhere(
        (item) => item.window?.id == 'morning_overview',
      );
      expect(firstItem.safeToRetry, isTrue);
      expect(firstItem.retryUntilUtc, DateTime.utc(2026, 12, 6, 9, 15));

      await reminderRepository.setQuietHours(
        enabled: true,
        startMinute: 540,
        endMinute: 600,
      );
      clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 6));
      coordinator = ReminderEvaluationCoordinator(
        reminderRepository: reminderRepository,
        taskRepository: taskRepository,
        clock: clock,
        timezoneResolver: _FixedTimezoneResolver(
          timezone: _FixedTimezone(
            identifier: 'Europe/London',
            localNow: DateTime(2026, 12, 6, 9, 6),
          ),
        ),
      );

      final ReminderEvaluationResult retried = await coordinator.evaluatePass();
      final ReminderEvaluationItem retryItem = retried.items.firstWhere(
        (item) => item.window?.id == 'morning_overview',
      );

      expect(retryItem.outcome, ReminderEvaluationOutcome.evaluated);
      expect(retryItem.record!.decisionCode, ReminderDecisionReason.quietHours);
      expect((taskRepository as _FailOnceTaskRepository).getAllCalls, 2);
    },
  );

  test(
    'retry resolves the current timezone instead of reusing the old zone',
    () async {
      tzdata.initializeTimeZones();
      await reminderRepository.setRemindersEnabled(true);
      taskRepository = _FailOnceTaskRepository();
      final _MutableTimezoneResolver resolver = _MutableTimezoneResolver(
        TimezoneIanaSnapshot(tz.getLocation('Europe/London')),
      );
      clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
      coordinator = ReminderEvaluationCoordinator(
        reminderRepository: reminderRepository,
        taskRepository: taskRepository,
        clock: clock,
        timezoneResolver: resolver,
      );

      final ReminderEvaluationResult failed = await coordinator.evaluatePass();
      final ReminderEvaluationItem failedItem = failed.items.firstWhere(
        (item) => item.window?.id == 'morning_overview',
      );
      expect(failedItem.retryUntilUtc, DateTime.utc(2026, 12, 6, 9, 15));

      resolver.timezone = TimezoneIanaSnapshot(
        tz.getLocation('America/New_York'),
      );
      clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 6));
      coordinator = ReminderEvaluationCoordinator(
        reminderRepository: reminderRepository,
        taskRepository: taskRepository,
        clock: clock,
        timezoneResolver: resolver,
      );

      final ReminderEvaluationResult retried = await coordinator.evaluatePass();

      expect(resolver.resolveCalls, 2);
      expect(retried.timezoneIdentifier, 'America/New_York');
      expect(
        retried.items.any(
          (item) =>
              item.window?.id == 'morning_overview' &&
              item.outcome == ReminderEvaluationOutcome.notDue,
        ),
        isTrue,
      );
      expect(
        await database.select(database.reminderCheckInRecords).get(),
        isEmpty,
      );
    },
  );

  test(
    'second occurrence of a repeated local window creates no record',
    () async {
      tzdata.initializeTimeZones();
      await reminderRepository.setRemindersEnabled(true);
      await reminderRepository.updateWindowPreference(
        windowId: 'morning_overview',
        localMinuteOfDay: 90,
      );
      final timezone = TimezoneIanaSnapshot(tz.getLocation('America/New_York'));
      final subject = ReminderEvaluationCoordinator(
        reminderRepository: reminderRepository,
        taskRepository: taskRepository,
        clock: _FixedClock(DateTime.utc(2026, 11, 1, 5, 30)),
        timezoneResolver: _FixedTimezoneResolver(timezone: timezone),
      );

      await subject.evaluatePass();
      clock = _FixedClock(DateTime.utc(2026, 11, 1, 6, 30));
      final secondOccurrence = ReminderEvaluationCoordinator(
        reminderRepository: reminderRepository,
        taskRepository: taskRepository,
        clock: clock,
        timezoneResolver: _FixedTimezoneResolver(timezone: timezone),
      );
      final result = await secondOccurrence.evaluatePass();

      expect(
        result.items.any(
          (item) =>
              item.window?.id == 'morning_overview' &&
              item.outcome == ReminderEvaluationOutcome.outsideGracePeriod,
        ),
        isTrue,
      );
      expect(
        await database.select(database.reminderCheckInRecords).get(),
        hasLength(1),
      );
    },
  );

  test(
    'ambiguous persistence reports an error and preserves the reread record',
    () async {
      final _CommitThenThrowReminderRepository ambiguousRepository =
          _CommitThenThrowReminderRepository(database);
      await ambiguousRepository.setRemindersEnabled(true);
      reminderRepository = ambiguousRepository;
      final ReminderEvaluationCoordinator subject = buildCoordinator(
        now: DateTime(2026, 12, 6, 9, 5),
      );

      final ReminderEvaluationResult result = await subject.evaluatePass();
      final ReminderEvaluationItem item = result.items.firstWhere(
        (item) => item.window?.id == 'morning_overview',
      );
      final record = await ambiguousRepository.getCheckInRecord(
        localDateKey: result.localDateKey,
        windowId: 'morning_overview',
      );

      expect(item.outcome, ReminderEvaluationOutcome.ambiguousPersistence);
      expect(item.error, isNotNull);
      expect(item.safeToRetry, isFalse);
      expect(item.record, record);
      expect(result.hasError, isTrue);
    },
  );
}

class _TransientSettingsRepository extends DriftReminderRepository {
  _TransientSettingsRepository(super.database);

  int settingsFailuresRemaining = 0;

  @override
  Future<ReminderSettingsSnapshot> getSettingsSnapshot() async {
    if (settingsFailuresRemaining > 0) {
      settingsFailuresRemaining--;
      throw StateError('temporary settings read failure');
    }
    return super.getSettingsSnapshot();
  }
}

class _CommitThenThrowReminderRepository extends DriftReminderRepository {
  _CommitThenThrowReminderRepository(super.database);

  @override
  Future<ReminderDecisionPersistenceResult> claimAndRecordDecision({
    required String localDateKey,
    required String windowId,
    required int windowMinuteOfDay,
    required int evaluatedAtUtcMs,
    int? opportunityExpiryUtcMs,
    int? catchUpUntilUtcMs,
    required ReminderDecisionReason decisionCode,
  }) async {
    await super.claimAndRecordDecision(
      localDateKey: localDateKey,
      windowId: windowId,
      windowMinuteOfDay: windowMinuteOfDay,
      evaluatedAtUtcMs: evaluatedAtUtcMs,
      opportunityExpiryUtcMs: opportunityExpiryUtcMs,
      catchUpUntilUtcMs: catchUpUntilUtcMs,
      decisionCode: decisionCode,
    );
    throw StateError('commit response was lost');
  }
}

class _FailOnceTaskRepository extends FakeTaskRepository {
  _FailOnceTaskRepository({super.tasks});

  int getAllCalls = 0;
  bool _failNext = true;

  @override
  Future<List<Task>> getAll() async {
    getAllCalls++;
    if (_failNext) {
      _failNext = false;
      throw StateError('temporary task snapshot failure');
    }
    return super.getAll();
  }
}

class _MutableTimezoneResolver implements IanaTimezoneResolver {
  _MutableTimezoneResolver(this.timezone);

  IanaReminderTimezoneSnapshot timezone;
  int resolveCalls = 0;

  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async {
    resolveCalls++;
    return timezone;
  }
}

class _FixedClock implements ReminderEvaluationClock {
  _FixedClock(this.value);

  final DateTime value;

  @override
  DateTime now() => value;
}

class _FixedTimezoneResolver implements IanaTimezoneResolver {
  _FixedTimezoneResolver({required this.timezone});

  final IanaReminderTimezoneSnapshot timezone;

  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async => timezone;
}

class _FixedTimezone implements IanaReminderTimezoneSnapshot {
  _FixedTimezone({required this.identifier, required this.localNow});

  @override
  final String identifier;
  final DateTime localNow;

  @override
  DateTime localDateTimeAt(DateTime instant) => localNow;

  @override
  DateTime resolveLocalStart({
    required DateTime civilDate,
    required int minuteOfDay,
  }) {
    final int hour = minuteOfDay ~/ 60;
    final int minute = minuteOfDay % 60;
    return DateTime.utc(
      civilDate.year,
      civilDate.month,
      civilDate.day,
      hour,
      minute,
    );
  }
}
