// Drift exposes the sqlite3 setup callback but not its database type.
// ignore_for_file: avoid_dynamic_calls

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart' hide Task;
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/core/database/tables/tasks.dart' show TaskStatus;
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/domain/task.dart' as domain;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('migrates the original v1 task schema and preserves its data', () async {
    final AppDatabase database = AppDatabase(_versionOneDatabase());
    addTearDown(database.close);

    final tasks = await database.select(database.tasks).get();
    expect(tasks, hasLength(1));
    final task = tasks.single;
    expect(task.id, 'legacy-v1');
    expect(task.title, 'Completed legacy task');
    expect(task.status, TaskStatus.completed);
    expect(task.priority.name, 'high');
    expect(task.dueDate, DateTime(2026, 12, 31));
    expect(task.plannedDate, isNull);
    expect(task.deletedAt, isNull);
    expect(task.completedAt, DateTime(2026, 10, 25, 16));

    expect(await database.select(database.taskHistoryEvents).get(), isEmpty);
    await _expectHistoryIndexes(database);
  });

  test('migrates the supported v2 schema and preserves task history', () async {
    final AppDatabase database = AppDatabase(_versionTwoDatabase());
    addTearDown(database.close);

    final tasks = await database.select(database.tasks).get();
    expect(tasks, hasLength(1));
    final task = tasks.single;
    expect(task.id, 'legacy-v2');
    expect(task.title, 'Planned legacy task');
    expect(task.status, TaskStatus.pending);
    expect(task.dueDate, DateTime(2026, 11, 2));
    expect(task.plannedDate, DateTime(2026, 10, 26));
    expect(task.deletedAt, isNull);
    expect(task.completedAt, isNull);

    final List<TaskHistoryEvent> events = await database
        .select(database.taskHistoryEvents)
        .get();
    expect(events, hasLength(1));
    expect(events.single.id, 'legacy-v2-event');
    expect(events.single.taskId, task.id);
    expect(events.single.eventType, TaskHistoryEventType.planned);
    expect(events.single.occurredAt, DateTime(2026, 10, 20, 9));
    expect(events.single.previousPlannedDate, isNull);
    expect(events.single.newPlannedDate, DateTime(2026, 10, 26));
    expect(events.single.previousDueDate, isNull);
    expect(events.single.newDueDate, DateTime(2026, 11, 2));

    await _expectHistoryIndexes(database);
  });

  test(
    'backfills completion markers without changing append-only history',
    () async {
      final AppDatabase database = AppDatabase(_versionThreeDatabase());
      addTearDown(database.close);

      final tasks = await database.select(database.tasks).get();
      final reopened = tasks.singleWhere((task) => task.id == 'reopened-v3');
      final completed = tasks.singleWhere((task) => task.id == 'completed-v3');
      final active = tasks.singleWhere((task) => task.id == 'active-v3');
      final deleted = tasks.singleWhere(
        (task) => task.id == 'deleted-reopened-v3',
      );
      expect(reopened.status, TaskStatus.pending);
      expect(reopened.archivedAt, isNull);
      expect(reopened.completedAt, DateTime(2026, 10, 21, 10));
      expect(reopened.createdAt, DateTime(2026, 10, 20, 9));
      expect(reopened.updatedAt, DateTime(2026, 10, 23, 9));
      expect(completed.status, TaskStatus.completed);
      expect(completed.archivedAt, isNull);
      expect(completed.completedAt, DateTime(2026, 10, 22, 12));
      expect(completed.createdAt, DateTime(2026, 10, 20, 9));
      expect(completed.updatedAt, DateTime(2026, 10, 22, 12));
      expect(active.status, TaskStatus.pending);
      expect(active.archivedAt, isNull);
      expect(active.completedAt, isNull);
      expect(active.createdAt, DateTime(2026, 10, 20, 9));
      expect(active.updatedAt, DateTime(2026, 10, 24, 9));
      expect(deleted.status, TaskStatus.pending);
      expect(deleted.archivedAt, isNull);
      expect(deleted.completedAt, DateTime(2026, 10, 19, 10));
      expect(deleted.createdAt, DateTime(2026, 10, 18, 9));
      expect(deleted.deletedAt, DateTime(2026, 10, 25, 9));
      expect(deleted.updatedAt, DateTime(2026, 10, 25, 8));

      final List<TaskHistoryEvent> events = await database
          .select(database.taskHistoryEvents)
          .get();
      expect(events, hasLength(6));
      expect(
        events.map(_historySnapshot),
        unorderedEquals(<_HistorySnapshot>[
          (
            id: 'reopened-v3-completed',
            taskId: 'reopened-v3',
            eventType: TaskHistoryEventType.completed,
            occurredAt: DateTime(2026, 10, 21, 10),
            previousPlannedDate: DateTime(2026, 10, 20),
            newPlannedDate: DateTime(2026, 10, 21),
            previousDueDate: DateTime(2026, 10, 30),
            newDueDate: DateTime(2026, 10, 31),
            previousStatus: 'pending',
            newStatus: 'completed',
          ),
          (
            id: 'reopened-v3-reopened',
            taskId: 'reopened-v3',
            eventType: TaskHistoryEventType.reopened,
            occurredAt: DateTime(2026, 10, 22, 10),
            previousPlannedDate: null,
            newPlannedDate: null,
            previousDueDate: null,
            newDueDate: null,
            previousStatus: 'completed',
            newStatus: 'pending',
          ),
          (
            id: 'active-v3-created',
            taskId: 'active-v3',
            eventType: TaskHistoryEventType.created,
            occurredAt: DateTime(2026, 10, 20, 9),
            previousPlannedDate: null,
            newPlannedDate: null,
            previousDueDate: null,
            newDueDate: null,
            previousStatus: null,
            newStatus: 'pending',
          ),
          (
            id: 'completed-v3-created',
            taskId: 'completed-v3',
            eventType: TaskHistoryEventType.created,
            occurredAt: DateTime(2026, 10, 20, 9),
            previousPlannedDate: null,
            newPlannedDate: null,
            previousDueDate: null,
            newDueDate: null,
            previousStatus: null,
            newStatus: 'pending',
          ),
          (
            id: 'deleted-reopened-v3-completed',
            taskId: 'deleted-reopened-v3',
            eventType: TaskHistoryEventType.completed,
            occurredAt: DateTime(2026, 10, 19, 10),
            previousPlannedDate: null,
            newPlannedDate: null,
            previousDueDate: null,
            newDueDate: null,
            previousStatus: 'pending',
            newStatus: 'completed',
          ),
          (
            id: 'deleted-reopened-v3-deleted',
            taskId: 'deleted-reopened-v3',
            eventType: TaskHistoryEventType.deleted,
            occurredAt: DateTime(2026, 10, 25, 9),
            previousPlannedDate: null,
            newPlannedDate: null,
            previousDueDate: null,
            newDueDate: null,
            previousStatus: 'pending',
            newStatus: null,
          ),
        ]),
      );

      final domain.Task updatedActiveTask = await DriftTaskRepository(
        database,
      ).update(active.id, const domain.TaskUpdate(title: 'Still editable'));
      expect(updatedActiveTask.title, 'Still editable');
      expect(updatedActiveTask.areDetailsLocked, isFalse);
      await _expectHistoryIndexes(database);
    },
  );

  test(
    'v4 migration adds archive state without changing task history',
    () async {
      final AppDatabase database = AppDatabase(_versionFourDatabase());
      addTearDown(database.close);

      final tasks = await database.select(database.tasks).get();
      final completed = tasks.singleWhere((task) => task.id == 'completed-v4');
      final deleted = tasks.singleWhere((task) => task.id == 'deleted-v4');
      expect(completed.status, TaskStatus.completed);
      expect(completed.completedAt, DateTime(2026, 10, 22, 12));
      expect(completed.updatedAt, DateTime(2026, 10, 22, 12));
      expect(completed.deletedAt, isNull);
      expect(completed.archivedAt, isNull);
      expect(deleted.status, TaskStatus.pending);
      expect(deleted.deletedAt, DateTime(2026, 10, 25, 9));
      expect(deleted.updatedAt, DateTime(2026, 10, 25, 8));
      expect(deleted.archivedAt, isNull);

      final List<TaskHistoryEvent> events = await database
          .select(database.taskHistoryEvents)
          .get();
      expect(
        events.map(_historySnapshot),
        unorderedEquals(<_HistorySnapshot>[
          (
            id: 'completed-v4-event',
            taskId: 'completed-v4',
            eventType: TaskHistoryEventType.completed,
            occurredAt: DateTime(2026, 10, 22, 12),
            previousPlannedDate: null,
            newPlannedDate: null,
            previousDueDate: null,
            newDueDate: null,
            previousStatus: 'pending',
            newStatus: 'completed',
          ),
          (
            id: 'deleted-v4-event',
            taskId: 'deleted-v4',
            eventType: TaskHistoryEventType.deleted,
            occurredAt: DateTime(2026, 10, 25, 9),
            previousPlannedDate: null,
            newPlannedDate: null,
            previousDueDate: null,
            newDueDate: null,
            previousStatus: 'pending',
            newStatus: null,
          ),
        ]),
      );
      await _expectHistoryIndexes(database);
    },
  );

  test(
    'migrates schema v5 without assigning tasks or rewriting history',
    () async {
      final AppDatabase database = AppDatabase(_versionFiveDatabase());
      addTearDown(database.close);

      expect(database.schemaVersion, 13);
      final tasks = await database.select(database.tasks).get();
      expect(tasks, hasLength(3));
      expect(tasks.map((task) => task.goalId), everyElement(isNull));
      expect(
        tasks.singleWhere((task) => task.id == 'archived-v5').archivedAt,
        DateTime(2026, 10, 27, 9),
      );
      expect(
        tasks.singleWhere((task) => task.id == 'deleted-v5').deletedAt,
        DateTime(2026, 10, 26, 9),
      );
      expect(await database.select(database.goals).get(), isEmpty);
      expect(await database.select(database.goalHistoryEvents).get(), isEmpty);

      final events = await database.select(database.taskHistoryEvents).get();
      expect(
        events.map(_historySnapshot),
        unorderedEquals(<_HistorySnapshot>[
          (
            id: 'created-v5',
            taskId: 'active-v5',
            eventType: TaskHistoryEventType.created,
            occurredAt: DateTime(2026, 10, 20, 9),
            previousPlannedDate: null,
            newPlannedDate: null,
            previousDueDate: null,
            newDueDate: null,
            previousStatus: null,
            newStatus: 'pending',
          ),
          (
            id: 'planned-v5-a',
            taskId: 'active-v5',
            eventType: TaskHistoryEventType.planned,
            occurredAt: DateTime(2026, 10, 21, 9),
            previousPlannedDate: null,
            newPlannedDate: DateTime(2026, 10, 25),
            previousDueDate: null,
            newDueDate: null,
            previousStatus: null,
            newStatus: null,
          ),
          (
            id: 'planned-v5-b',
            taskId: 'active-v5',
            eventType: TaskHistoryEventType.planned,
            occurredAt: DateTime(2026, 10, 22, 9),
            previousPlannedDate: null,
            newPlannedDate: DateTime(2026, 10, 25),
            previousDueDate: null,
            newDueDate: null,
            previousStatus: null,
            newStatus: null,
          ),
        ]),
      );
      expect(
        events.map((event) => (event.previousGoalId, event.newGoalId)),
        everyElement((null, null)),
      );
      await _expectHistoryIndexes(database);
    },
  );

  test('migrates schema v6 without changing task or Goal data', () async {
    final AppDatabase database = AppDatabase(_versionSixDatabase());
    addTearDown(database.close);

    expect(database.schemaVersion, 13);
    final task = await database.select(database.tasks).getSingle();
    expect(task.id, 'preserved-v6');
    expect(task.goalId, 'preserved-goal-v6');
    expect(task.status, TaskStatus.completed);
    expect(task.plannedDate, DateTime(2026, 10, 25));
    expect(task.dueDate, DateTime(2026, 10, 30));
    expect(task.completedAt, DateTime(2026, 10, 24, 18));

    final goal = await database.select(database.goals).getSingle();
    expect(goal.id, 'preserved-goal-v6');
    expect(goal.title, 'Existing Goal');
    expect(goal.createdAt, DateTime(2026, 10, 20, 9));

    final goalEvent = await database
        .select(database.goalHistoryEvents)
        .getSingle();
    expect(goalEvent.id, 'preserved-goal-event-v6');
    expect(goalEvent.goalId, 'preserved-goal-v6');
    expect(goalEvent.eventType.name, 'created');
    expect(goalEvent.occurredAt, DateTime(2026, 10, 20, 9));
    expect(await database.select(database.reminderWorkAttempts).get(), isEmpty);

    final taskEvent = await database
        .select(database.taskHistoryEvents)
        .getSingle();
    expect(taskEvent.id, 'preserved-completion-v6');
    expect(taskEvent.occurredAt, DateTime(2026, 10, 24, 18));
    expect(taskEvent.newStatus, 'completed');

    final preferences = await database
        .select(database.reminderPreferences)
        .getSingle();
    expect(preferences.id, 'local');
    expect(preferences.remindersEnabled, isFalse);
    expect(preferences.quietHoursEnabled, isTrue);
    expect(preferences.quietHoursStartMinute, 1380);
    expect(preferences.quietHoursEndMinute, 480);

    final windows = await database
        .select(database.reminderWindowPreferences)
        .get();
    expect(
      windows.map((window) => (window.windowId, window.localMinuteOfDay)),
      unorderedEquals(<(String, int)>[
        ('morning_overview', 540),
        ('afternoon_progress', 840),
        ('evening_progress', 1080),
        ('day_wrap_up', 1320),
      ]),
    );
    expect(windows.every((window) => window.enabled), isTrue);
    expect(await database.select(database.reminderWorkAttempts).get(), isEmpty);
    await _expectHistoryIndexes(database);
  });

  test('fresh databases have the current schema and history indexes', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    expect(database.schemaVersion, 13);
    expect(await database.select(database.tasks).get(), isEmpty);
    expect(await database.select(database.goals).get(), isEmpty);
    expect(await database.select(database.taskHistoryEvents).get(), isEmpty);
    expect(await database.select(database.goalHistoryEvents).get(), isEmpty);
    expect(
      await database.select(database.reminderPreferences).get(),
      hasLength(1),
    );
    expect(
      await database.select(database.reminderWindowPreferences).get(),
      hasLength(4),
    );
    expect(await database.select(database.reminderWorkAttempts).get(), isEmpty);
    await _expectHistoryIndexes(database);
  });

  test(
    'v9 migration adds nullable immutable opportunity expiry without rewriting rows',
    () async {
      final AppDatabase database = AppDatabase(_versionNineDatabase());
      addTearDown(database.close);

      final record = await database
          .select(database.reminderCheckInRecords)
          .getSingle();

      expect(database.schemaVersion, 13);
      expect(record.localDateKey, '2026-12-06');
      expect(record.windowId, 'morning_overview');
      expect(record.decisionCode, 'eligible');
      expect(record.state, 'ready');
      expect(record.opportunityExpiryUtcMs, isNull);
      expect(
        (await database.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        13,
      );
    },
  );

  test(
    'v11 migration adds catch-up fields without rewriting reminder records',
    () async {
      final AppDatabase database = AppDatabase(_versionElevenDatabase());
      addTearDown(database.close);

      final checkIn = await database
          .select(database.reminderCheckInRecords)
          .getSingle();
      expect(checkIn.localDateKey, '2026-12-06');
      expect(checkIn.windowId, 'morning_overview');
      expect(checkIn.opportunityExpiryUtcMs, 1796558400000);
      expect(checkIn.catchUpUntilUtcMs, isNull);

      final attempt = await database
          .select(database.reminderWorkAttempts)
          .getSingle();
      expect(attempt.localDateKey, '2026-12-06');
      expect(attempt.windowId, 'morning_overview');
      expect(attempt.scheduledStartUtcMs, 1796557500000);
      expect(attempt.originalExpiryUtcMs, 1796558400000);
      expect(attempt.attemptCount, 0);
      expect(attempt.catchUpUntilUtcMs, isNull);
      expect(attempt.opportunityState, 'pending');
      expect(attempt.coalescedIntoWindowId, isNull);

      final event = await database
          .select(database.reminderExecutionEvents)
          .getSingle();
      expect(event.eventId, 'preserved-v11-event');
      expect(event.opportunityKey, '2026-12-06:morning_overview');
      expect(event.catchUpUntilUtcMs, isNull);
      expect(database.schemaVersion, 13);
    },
  );

  test(
    'v11 migration resumes when some catch-up columns already exist',
    () async {
      final AppDatabase database = AppDatabase(
        _versionElevenDatabase(partiallyMigrated: true),
      );
      addTearDown(database.close);

      final checkIn = await database
          .select(database.reminderCheckInRecords)
          .getSingle();
      final attempt = await database
          .select(database.reminderWorkAttempts)
          .getSingle();
      final event = await database
          .select(database.reminderExecutionEvents)
          .getSingle();

      expect(checkIn.catchUpUntilUtcMs, isNull);
      expect(attempt.catchUpUntilUtcMs, isNull);
      expect(attempt.opportunityState, 'pending');
      expect(attempt.coalescedIntoWindowId, isNull);
      expect(event.catchUpUntilUtcMs, isNull);
      expect(database.schemaVersion, 13);
    },
  );

  test(
    'v8 migration adds attempt state without changing existing rows',
    () async {
      late dynamic sqliteDatabase;
      final AppDatabase database = AppDatabase(
        _versionSevenDatabase(
          captureDatabase: (dynamic rawDatabase) {
            sqliteDatabase = rawDatabase;
          },
        ),
      );
      addTearDown(database.close);

      final records = await database
          .select(database.reminderCheckInRecords)
          .get();
      expect(records, hasLength(7));
      final List<List<Object?>> originalLedgerRows = _rawV7LedgerRows(
        sqliteDatabase,
      );
      final List<List<Object?>> originalTaskRows = <List<Object?>>[
        for (final dynamic row in sqliteDatabase.select(
          '''
          SELECT id, title, status, priority, created_at, updated_at,
                 completed_at
          FROM tasks ORDER BY id
        '''
              .trim(),
        ))
          <Object?>[
            row['id'],
            row['title'],
            row['status'],
            row['priority'],
            row['created_at'],
            row['updated_at'],
            row['completed_at'],
          ],
      ];

      sqliteDatabase.execute('DROP TABLE reminder_work_attempts');
      sqliteDatabase.execute('DROP TABLE reminder_execution_events');
      sqliteDatabase.execute(
        'ALTER TABLE reminder_check_in_records '
        'DROP COLUMN opportunity_expiry_utc_ms',
      );
      sqliteDatabase.execute(
        'ALTER TABLE reminder_check_in_records '
        'DROP COLUMN catch_up_until_utc_ms',
      );
      sqliteDatabase.execute('PRAGMA user_version = 8');
      final AppDatabase migratedDatabase = AppDatabase(
        NativeDatabase.opened(sqliteDatabase, closeUnderlyingOnClose: false),
      );
      addTearDown(migratedDatabase.close);

      expect(
        await migratedDatabase
            .select(migratedDatabase.reminderWorkAttempts)
            .get(),
        isEmpty,
      );
      expect(_rawV7LedgerRows(sqliteDatabase), originalLedgerRows);
      expect(<List<Object?>>[
        for (final dynamic row in sqliteDatabase.select(
          '''
            SELECT id, title, status, priority, created_at, updated_at,
                   completed_at
            FROM tasks ORDER BY id
          '''
              .trim(),
        ))
          <Object?>[
            row['id'],
            row['title'],
            row['status'],
            row['priority'],
            row['created_at'],
            row['updated_at'],
            row['completed_at'],
          ],
      ], originalTaskRows);
      expect(
        sqliteDatabase.select('PRAGMA user_version').single['user_version'],
        13,
      );
    },
  );

  test(
    'v8 migration rolls back if the work-attempt table already exists',
    () async {
      late dynamic sqliteDatabase;
      final AppDatabase database = AppDatabase(
        NativeDatabase.memory(
          setup: (dynamic rawDatabase) {
            sqliteDatabase = rawDatabase;
            rawDatabase.execute(
              'CREATE TABLE reminder_work_attempts (sentinel INTEGER NOT NULL)',
            );
            rawDatabase.execute('PRAGMA user_version = 8');
          },
        ),
      );
      addTearDown(database.close);

      await expectLater(
        database.select(database.reminderWorkAttempts).get(),
        throwsA(
          predicate(
            (Object error) =>
                error.toString().contains('unversioned attempt table'),
          ),
        ),
      );
      expect(
        sqliteDatabase.select('PRAGMA user_version').single['user_version'],
        8,
      );
      expect(
        sqliteDatabase.select('PRAGMA table_info(reminder_work_attempts)'),
        hasLength(1),
      );
    },
  );

  test(
    'v7 migration preserves reminder records and enforces accepted attempts',
    () async {
      final AppDatabase database = AppDatabase(_versionSevenDatabase());
      addTearDown(database.close);

      final records = await database
          .select(database.reminderCheckInRecords)
          .get();
      expect(
        await database.select(database.reminderWorkAttempts).get(),
        isEmpty,
      );
      expect(records, hasLength(7));
      expect(
        records.map(
          (record) => (
            record.localDateKey,
            record.windowId,
            record.windowMinuteOfDay,
            record.evaluatedAtUtcMs,
            record.decisionCode,
            record.state,
            record.attemptCount,
            record.lastAttemptAtUtcMs,
            record.platformAcceptedAtUtcMs,
            record.lastErrorCode,
          ),
        ),
        unorderedEquals(<
          (String, String, int, int, String?, String, int, int?, int?, String?)
        >[
          (
            '2026-10-25',
            'morning_overview',
            540,
            100,
            'no_pending_tasks',
            'suppressed',
            0,
            null,
            null,
            null,
          ),
          (
            '2026-10-25',
            'afternoon_progress',
            840,
            150,
            'eligible',
            'ready',
            0,
            null,
            null,
            null,
          ),
          (
            '2026-10-25',
            'evening_progress',
            1080,
            200,
            'eligible',
            'submitting',
            1,
            200,
            null,
            null,
          ),
          (
            '2026-10-25',
            'day_wrap_up',
            1320,
            300,
            'eligible',
            'accepted_by_platform',
            1,
            300,
            301,
            null,
          ),
          (
            '2026-10-26',
            'morning_overview',
            540,
            400,
            'eligible',
            'failed',
            1,
            400,
            null,
            'platform_error',
          ),
          (
            '2026-10-26',
            'afternoon_progress',
            840,
            500,
            'eligible',
            'unknown',
            1,
            500,
            null,
            'outcome_unknown',
          ),
          (
            '2026-10-26',
            'evening_progress',
            1080,
            600,
            'eligible',
            'expired',
            0,
            null,
            null,
            null,
          ),
        ]),
      );

      final preferences =
          (await database.select(database.reminderPreferences).get()).single;
      expect(preferences.remindersEnabled, isTrue);
      expect(preferences.quietHoursStartMinute, 1380);
      expect(preferences.quietHoursEndMinute, 480);
      expect(preferences.updatedAtUtcMs, 700);
      final windowPreferences = await database
          .select(database.reminderWindowPreferences)
          .get();
      expect(
        windowPreferences.map(
          (window) =>
              (window.windowId, window.enabled, window.localMinuteOfDay),
        ),
        unorderedEquals(<(String, bool, int)>[
          ('morning_overview', true, 555),
          ('afternoon_progress', true, 840),
          ('evening_progress', true, 1080),
          ('day_wrap_up', true, 1320),
        ]),
      );
      final legacyTask = (await database.select(database.tasks).get()).single;
      expect(legacyTask.id, 'legacy-v7-task');
      expect(legacyTask.title, 'Unchanged legacy task');
      expect(legacyTask.priority.name, 'high');

      await expectLater(
        database
            .into(database.reminderCheckInRecords)
            .insert(
              ReminderCheckInRecordsCompanion.insert(
                localDateKey: '2026-10-27',
                windowId: 'morning_overview',
                windowMinuteOfDay: 540,
                evaluatedAtUtcMs: 600,
                decisionCode: const drift.Value('eligible'),
                state: 'accepted_by_platform',
                attemptCount: 0,
                lastAttemptAtUtcMs: const drift.Value(null),
                platformAcceptedAtUtcMs: const drift.Value(601),
                lastErrorCode: const drift.Value(null),
              ),
            ),
        throwsA(
          predicate(
            (Object error) =>
                error.toString().contains('CHECK constraint failed'),
          ),
        ),
      );

      final indexes = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name = 'idx_reminder_check_in_records_state'",
          )
          .get();
      expect(indexes, hasLength(1));
    },
  );
  test(
    'v7 migration rejects accepted records without an attempt atomically',
    () async {
      late dynamic sqliteDatabase;
      late List<List<Object?>> originalRows;
      final AppDatabase database = AppDatabase(
        _versionSevenDatabase(
          invalidAcceptedRecord: true,
          captureDatabase: (dynamic rawDatabase) {
            sqliteDatabase = rawDatabase;
            originalRows = _rawV7LedgerRows(rawDatabase);
          },
        ),
      );
      addTearDown(database.close);

      await expectLater(
        database.select(database.reminderCheckInRecords).get(),
        throwsA(
          predicate(
            (Object error) =>
                error.toString().contains('accepted records lack an attempt'),
          ),
        ),
      );

      expect(_rawV7LedgerRows(sqliteDatabase), equals(originalRows));
      _expectV7MigrationArtifactsUnchanged(sqliteDatabase);
      final accepted = sqliteDatabase.select('''
      SELECT attempt_count, last_attempt_at_utc_ms, platform_accepted_at_utc_ms
      FROM reminder_check_in_records
      WHERE state = 'accepted_by_platform'
    ''').single;
      expect(accepted['attempt_count'], 0);
      expect(accepted['last_attempt_at_utc_ms'], isNull);
      expect(accepted['platform_accepted_at_utc_ms'], 301);
    },
  );

  test(
    'v7 migration rolls back a failed table rebuild and can be retried',
    () async {
      late dynamic sqliteDatabase;
      late List<List<Object?>> originalRows;
      final AppDatabase database = AppDatabase(
        _versionSevenDatabase(
          restrictLedgerDrop: true,
          captureDatabase: (dynamic rawDatabase) {
            sqliteDatabase = rawDatabase;
            originalRows = _rawV7LedgerRows(rawDatabase);
          },
        ),
      );
      addTearDown(database.close);

      await expectLater(
        database.select(database.reminderCheckInRecords).get(),
        throwsA(
          predicate(
            (Object error) =>
                error.toString().contains('FOREIGN KEY constraint failed'),
          ),
        ),
      );

      expect(_rawV7LedgerRows(sqliteDatabase), equals(originalRows));
      _expectV7MigrationArtifactsUnchanged(sqliteDatabase);

      sqliteDatabase.execute('DROP TABLE reminder_migration_guard');
      expect(
        sqliteDatabase.select('''
          SELECT name FROM sqlite_master
          WHERE type = 'table' AND name = 'reminder_migration_guard'
        '''),
        isEmpty,
      );
      final AppDatabase retryDatabase = AppDatabase(
        NativeDatabase.opened(sqliteDatabase, closeUnderlyingOnClose: false),
      );
      addTearDown(retryDatabase.close);
      final migratedRecords = await retryDatabase
          .select(retryDatabase.reminderCheckInRecords)
          .get();
      expect(migratedRecords, hasLength(7));
      expect(
        sqliteDatabase.select('PRAGMA user_version').single['user_version'],
        13,
      );
      expect(
        sqliteDatabase.select('''
        SELECT name FROM sqlite_master
        WHERE type = 'table' AND name = 'reminder_check_in_records_v8'
      '''),
        isEmpty,
      );
    },
  );
}

void _expectV7MigrationArtifactsUnchanged(dynamic sqliteDatabase) {
  expect(
    sqliteDatabase.select('PRAGMA user_version').single['user_version'],
    7,
  );
  expect(
    sqliteDatabase.select('''
      SELECT name FROM sqlite_master
      WHERE type = 'table' AND name = 'reminder_check_in_records'
    '''),
    hasLength(1),
  );
  expect(
    sqliteDatabase.select('''
      SELECT name FROM sqlite_master
      WHERE type = 'table' AND name = 'reminder_check_in_records_v8'
    '''),
    isEmpty,
  );
  expect(
    sqliteDatabase.select('''
      SELECT name FROM sqlite_master
      WHERE type = 'index'
        AND name = 'idx_reminder_check_in_records_state'
    '''),
    hasLength(1),
  );
}

List<List<Object?>> _rawV7LedgerRows(dynamic sqliteDatabase) {
  final List<List<Object?>> rows = <List<Object?>>[];
  for (final dynamic row in sqliteDatabase.select('''
    SELECT local_date_key, window_id, window_minute_of_day,
           evaluated_at_utc_ms, decision_code, state, attempt_count,
           last_attempt_at_utc_ms, platform_accepted_at_utc_ms,
           last_error_code
    FROM reminder_check_in_records
    ORDER BY local_date_key, window_id
  ''')) {
    rows.add(<Object?>[
      row['local_date_key'],
      row['window_id'],
      row['window_minute_of_day'],
      row['evaluated_at_utc_ms'],
      row['decision_code'],
      row['state'],
      row['attempt_count'],
      row['last_attempt_at_utc_ms'],
      row['platform_accepted_at_utc_ms'],
      row['last_error_code'],
    ]);
  }
  return rows;
}

drift.QueryExecutor _versionNineDatabase() => NativeDatabase.memory(
  setup: (dynamic database) {
    database.execute('''
        CREATE TABLE reminder_check_in_records (
          local_date_key TEXT NOT NULL,
          window_id TEXT NOT NULL,
          window_minute_of_day INTEGER NOT NULL,
          evaluated_at_utc_ms INTEGER NOT NULL,
          decision_code TEXT,
          state TEXT NOT NULL,
          attempt_count INTEGER NOT NULL,
          last_attempt_at_utc_ms INTEGER,
          platform_accepted_at_utc_ms INTEGER,
          last_error_code TEXT,
          PRIMARY KEY (local_date_key, window_id)
        )
      ''');
    database.execute('''
        CREATE TABLE reminder_work_attempts (
          local_date_key TEXT NOT NULL,
          window_id TEXT NOT NULL,
          scheduled_start_utc_ms INTEGER NOT NULL,
          original_expiry_utc_ms INTEGER NOT NULL,
          attempt_count INTEGER NOT NULL,
          in_progress INTEGER NOT NULL,
          owner_process_id INTEGER,
          lease_until_utc_ms INTEGER,
          updated_at_utc_ms INTEGER NOT NULL,
          PRIMARY KEY (local_date_key, window_id)
        )
      ''');
    database.execute('''
        INSERT INTO reminder_check_in_records (
          local_date_key, window_id, window_minute_of_day,
          evaluated_at_utc_ms, decision_code, state, attempt_count,
          last_attempt_at_utc_ms, platform_accepted_at_utc_ms, last_error_code
        ) VALUES (
          '2026-12-06', 'morning_overview', 540, 1796557500000,
          'eligible', 'ready', 0, NULL, NULL, NULL
        )
      ''');
    database.execute('PRAGMA user_version = 9');
  },
);

drift.QueryExecutor _versionElevenDatabase({bool partiallyMigrated = false}) =>
    NativeDatabase.memory(
      setup: (dynamic database) {
        database.execute('''
        CREATE TABLE reminder_check_in_records (
          local_date_key TEXT NOT NULL,
          window_id TEXT NOT NULL,
          window_minute_of_day INTEGER NOT NULL,
          evaluated_at_utc_ms INTEGER NOT NULL,
          opportunity_expiry_utc_ms INTEGER,
          decision_code TEXT,
          state TEXT NOT NULL,
          attempt_count INTEGER NOT NULL,
          last_attempt_at_utc_ms INTEGER,
          platform_accepted_at_utc_ms INTEGER,
          last_error_code TEXT,
          PRIMARY KEY (local_date_key, window_id)
        )
      ''');
        database.execute('''
        CREATE TABLE reminder_work_attempts (
          local_date_key TEXT NOT NULL,
          window_id TEXT NOT NULL,
          scheduled_start_utc_ms INTEGER NOT NULL,
          original_expiry_utc_ms INTEGER NOT NULL,
          attempt_count INTEGER NOT NULL,
          in_progress INTEGER NOT NULL,
          owner_process_id INTEGER,
          lease_until_utc_ms INTEGER,
          updated_at_utc_ms INTEGER NOT NULL,
          PRIMARY KEY (local_date_key, window_id)
        )
      ''');
        database.execute('''
        CREATE TABLE reminder_execution_events (
          event_id TEXT NOT NULL PRIMARY KEY,
          execution_id TEXT,
          opportunity_key TEXT NOT NULL,
          event_type TEXT NOT NULL,
          occurred_at_utc_ms INTEGER NOT NULL,
          local_date_key TEXT,
          window_id TEXT,
          scheduled_start_utc_ms INTEGER,
          original_expiry_utc_ms INTEGER,
          evaluation_at_utc_ms INTEGER,
          outcome_code TEXT,
          reason_code TEXT,
          opportunity_expired INTEGER,
          attempt_reservation_status TEXT,
          attempt_count INTEGER,
          eligible_pending_task_count INTEGER,
          content_provider_id TEXT,
          content_category TEXT,
          duration_ms INTEGER,
          error_type TEXT
        )
      ''');
        if (partiallyMigrated) {
          database.execute(
            'ALTER TABLE reminder_check_in_records '
            'ADD COLUMN catch_up_until_utc_ms INTEGER',
          );
          database.execute(
            "ALTER TABLE reminder_work_attempts "
            "ADD COLUMN catch_up_until_utc_ms INTEGER",
          );
          database.execute(
            "ALTER TABLE reminder_work_attempts "
            "ADD COLUMN opportunity_state TEXT NOT NULL DEFAULT 'pending'",
          );
          database.execute(
            'ALTER TABLE reminder_execution_events '
            'ADD COLUMN catch_up_until_utc_ms INTEGER',
          );
        }
        database.execute('''
        INSERT INTO reminder_check_in_records (
          local_date_key, window_id, window_minute_of_day,
          evaluated_at_utc_ms, opportunity_expiry_utc_ms, decision_code,
          state, attempt_count
        ) VALUES (
          '2026-12-06', 'morning_overview', 540, 1796557500000,
          1796558400000, 'eligible', 'ready', 0
        )
      ''');
        database.execute('''
        INSERT INTO reminder_work_attempts (
          local_date_key, window_id, scheduled_start_utc_ms,
          original_expiry_utc_ms, attempt_count, in_progress,
          owner_process_id, lease_until_utc_ms, updated_at_utc_ms
        ) VALUES (
          '2026-12-06', 'morning_overview', 1796557500000,
          1796558400000, 0, 0, NULL, NULL, 1796557500000
        )
      ''');
        database.execute('''
        INSERT INTO reminder_execution_events (
          event_id, opportunity_key, event_type, occurred_at_utc_ms
        ) VALUES (
          'preserved-v11-event', '2026-12-06:morning_overview',
          'worker_started', 1796557500000
        )
      ''');
        database.execute('PRAGMA user_version = 11');
      },
    );

drift.QueryExecutor _versionSevenDatabase({
  bool invalidAcceptedRecord = false,
  bool restrictLedgerDrop = false,
  void Function(dynamic database)? captureDatabase,
}) {
  return NativeDatabase.memory(
    setup: (database) {
      database.execute('''
        CREATE TABLE reminder_check_in_records (
          local_date_key TEXT NOT NULL,
          window_id TEXT NOT NULL,
          window_minute_of_day INTEGER NOT NULL,
          evaluated_at_utc_ms INTEGER NOT NULL,
          decision_code TEXT,
          state TEXT NOT NULL,
          attempt_count INTEGER NOT NULL,
          last_attempt_at_utc_ms INTEGER,
          platform_accepted_at_utc_ms INTEGER,
          last_error_code TEXT,
          PRIMARY KEY (local_date_key, window_id),
          CHECK (window_id IN (
            'morning_overview',
            'afternoon_progress',
            'evening_progress',
            'day_wrap_up'
          )),
          CHECK (window_minute_of_day BETWEEN 0 AND 1439),
          CHECK (state IN (
            'suppressed',
            'ready',
            'submitting',
            'accepted_by_platform',
            'failed',
            'unknown',
            'expired'
          )),
          CHECK (decision_code IS NULL OR decision_code IN (
            'eligible',
            'no_pending_tasks',
            'window_disabled',
            'already_notified',
            'quiet_hours'
          )),
          CHECK (attempt_count >= 0),
          CHECK (
            state <> 'accepted_by_platform'
            OR platform_accepted_at_utc_ms IS NOT NULL
          ),
          CHECK (
            platform_accepted_at_utc_ms IS NULL
            OR state = 'accepted_by_platform'
          ),
          CHECK (decision_code IS NOT NULL OR state IN ('ready', 'expired')),
          CHECK (
            state <> 'suppressed'
            OR (decision_code IS NOT NULL AND decision_code <> 'eligible')
          ),
          CHECK (
            state NOT IN (
              'submitting',
              'accepted_by_platform',
              'failed',
              'unknown'
            )
            OR decision_code = 'eligible'
          )
        )
      ''');
      database.execute(
        'CREATE INDEX idx_reminder_check_in_records_state '
        'ON reminder_check_in_records(state)',
      );
      database.execute('''
        CREATE TABLE reminder_preferences (
          id TEXT NOT NULL PRIMARY KEY,
          reminders_enabled INTEGER NOT NULL DEFAULT 0,
          quiet_hours_enabled INTEGER NOT NULL DEFAULT 1,
          quiet_hours_start_minute INTEGER NOT NULL DEFAULT 1380,
          quiet_hours_end_minute INTEGER NOT NULL DEFAULT 480,
          updated_at_utc_ms INTEGER NOT NULL,
          CHECK (id = 'local'),
          CHECK (quiet_hours_start_minute BETWEEN 0 AND 1439),
          CHECK (quiet_hours_end_minute BETWEEN 0 AND 1439),
          CHECK (
            quiet_hours_enabled = 0
            OR quiet_hours_start_minute != quiet_hours_end_minute
          )
        )
      ''');
      database.execute('''
        CREATE TABLE reminder_window_preferences (
          window_id TEXT NOT NULL PRIMARY KEY,
          enabled INTEGER NOT NULL,
          local_minute_of_day INTEGER NOT NULL,
          updated_at_utc_ms INTEGER NOT NULL,
          CHECK (window_id IN (
            'morning_overview',
            'afternoon_progress',
            'evening_progress',
            'day_wrap_up'
          )),
          CHECK (local_minute_of_day BETWEEN 0 AND 1439),
          UNIQUE (local_minute_of_day)
        )
      ''');
      database.execute('''
        CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          priority TEXT NOT NULL DEFAULT 'medium',
          due_date INTEGER,
          planned_date INTEGER,
          goal_id TEXT,
          deleted_at INTEGER,
          archived_at INTEGER,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          completed_at INTEGER
        )
      ''');
      database.execute('CREATE INDEX idx_tasks_goal_id ON tasks(goal_id)');
      database.execute('''
        INSERT INTO reminder_preferences (
          id, reminders_enabled, quiet_hours_enabled,
          quiet_hours_start_minute, quiet_hours_end_minute, updated_at_utc_ms
        ) VALUES ('local', 1, 1, 1380, 480, 700)
      ''');
      const List<(String, int)> reminderWindows = <(String, int)>[
        ('morning_overview', 555),
        ('afternoon_progress', 840),
        ('evening_progress', 1080),
        ('day_wrap_up', 1320),
      ];
      for (final (String windowId, int minute) in reminderWindows) {
        database.execute(
          '''
          INSERT INTO reminder_window_preferences (
            window_id, enabled, local_minute_of_day, updated_at_utc_ms
          ) VALUES (?, 1, ?, 701)
        ''',
          <Object?>[windowId, minute],
        );
      }
      database.execute('''
        INSERT INTO tasks (
          id, title, status, priority, created_at, updated_at
        ) VALUES ('legacy-v7-task', 'Unchanged legacy task', 'pending', 'high', 10, 20)
      ''');
      final List<List<Object?>> records = <List<Object?>>[
        <Object?>[
          '2026-10-25',
          'morning_overview',
          540,
          100,
          'no_pending_tasks',
          'suppressed',
          0,
          null,
          null,
          null,
        ],
        <Object?>[
          '2026-10-25',
          'afternoon_progress',
          840,
          150,
          'eligible',
          'ready',
          0,
          null,
          null,
          null,
        ],
        <Object?>[
          '2026-10-25',
          'evening_progress',
          1080,
          200,
          'eligible',
          'submitting',
          1,
          200,
          null,
          null,
        ],
        <Object?>[
          '2026-10-25',
          'day_wrap_up',
          1320,
          300,
          'eligible',
          'accepted_by_platform',
          1,
          300,
          301,
          null,
        ],
        <Object?>[
          '2026-10-26',
          'morning_overview',
          540,
          400,
          'eligible',
          'failed',
          1,
          400,
          null,
          'platform_error',
        ],
        <Object?>[
          '2026-10-26',
          'afternoon_progress',
          840,
          500,
          'eligible',
          'unknown',
          1,
          500,
          null,
          'outcome_unknown',
        ],
        <Object?>[
          '2026-10-26',
          'evening_progress',
          1080,
          600,
          'eligible',
          'expired',
          0,
          null,
          null,
          null,
        ],
      ];
      if (invalidAcceptedRecord) {
        records[3][6] = 0;
        records[3][7] = null;
      }
      for (final List<Object?> record in records) {
        database.execute('''
          INSERT INTO reminder_check_in_records (
            local_date_key, window_id, window_minute_of_day,
            evaluated_at_utc_ms, decision_code, state, attempt_count,
            last_attempt_at_utc_ms, platform_accepted_at_utc_ms,
            last_error_code
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''', record);
      }
      if (restrictLedgerDrop) {
        database.execute('PRAGMA foreign_keys = ON');
        database.execute('''
          CREATE TABLE reminder_migration_guard (
            local_date_key TEXT NOT NULL,
            window_id TEXT NOT NULL,
            FOREIGN KEY (local_date_key, window_id)
              REFERENCES reminder_check_in_records(local_date_key, window_id)
          )
        ''');
        database.execute('''
          INSERT INTO reminder_migration_guard (local_date_key, window_id)
          VALUES ('2026-10-25', 'day_wrap_up')
        ''');
      }
      database.execute('PRAGMA user_version = 7');
      captureDatabase?.call(database);
    },
  );
}

drift.QueryExecutor _versionSixDatabase() {
  return NativeDatabase.memory(
    setup: (database) {
      database.execute('''
        CREATE TABLE goals (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          target_date INTEGER,
          status TEXT NOT NULL DEFAULT 'active',
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          completed_at INTEGER,
          archived_at INTEGER
        )
      ''');
      database.execute('''
        CREATE TABLE goal_history_events (
          id TEXT NOT NULL PRIMARY KEY,
          goal_id TEXT NOT NULL,
          event_type TEXT NOT NULL,
          occurred_at INTEGER NOT NULL,
          previous_status TEXT,
          new_status TEXT
        )
      ''');
      database.execute(
        'CREATE INDEX idx_goal_history_events_goal_id ON goal_history_events(goal_id)',
      );
      database.execute(
        'CREATE INDEX idx_goal_history_events_occurred_at ON goal_history_events(occurred_at)',
      );
      database.execute('''
        CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          priority TEXT NOT NULL DEFAULT 'medium',
          due_date INTEGER,
          planned_date INTEGER,
          goal_id TEXT,
          deleted_at INTEGER,
          archived_at INTEGER,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          completed_at INTEGER
        )
      ''');
      database.execute('CREATE INDEX idx_tasks_goal_id ON tasks(goal_id)');
      database.execute('''
        CREATE TABLE task_history_events (
          id TEXT NOT NULL PRIMARY KEY,
          task_id TEXT NOT NULL,
          event_type TEXT NOT NULL,
          occurred_at INTEGER NOT NULL,
          previous_planned_date INTEGER,
          new_planned_date INTEGER,
          previous_due_date INTEGER,
          new_due_date INTEGER,
          previous_status TEXT,
          new_status TEXT,
          previous_goal_id TEXT,
          new_goal_id TEXT
        )
      ''');
      database.execute(
        'CREATE INDEX idx_task_history_events_task_id ON task_history_events(task_id)',
      );
      database.execute(
        'CREATE INDEX idx_task_history_events_occurred_at ON task_history_events(occurred_at)',
      );
      database.execute(
        '''
        INSERT INTO goals (id, title, created_at, updated_at)
        VALUES (?, ?, ?, ?)
        ''',
        <Object?>[
          'preserved-goal-v6',
          'Existing Goal',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 20, 9)),
        ],
      );
      database.execute(
        '''
        INSERT INTO goal_history_events (
          id, goal_id, event_type, occurred_at, new_status
        ) VALUES (?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'preserved-goal-event-v6',
          'preserved-goal-v6',
          'created',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          'active',
        ],
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, due_date, planned_date, goal_id,
          created_at, updated_at, completed_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'preserved-v6',
          'Existing completed task',
          'completed',
          'high',
          _dateSeconds(DateTime(2026, 10, 30)),
          _dateSeconds(DateTime(2026, 10, 25)),
          'preserved-goal-v6',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 24, 18)),
          _dateSeconds(DateTime(2026, 10, 24, 18)),
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, previous_status, new_status
        ) VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'preserved-completion-v6',
          'preserved-v6',
          'completed',
          _dateSeconds(DateTime(2026, 10, 24, 18)),
          'pending',
          'completed',
        ],
      );
      database.execute('PRAGMA user_version = 6');
    },
  );
}

drift.QueryExecutor _versionFiveDatabase() {
  return NativeDatabase.memory(
    setup: (database) {
      database.execute('''
        CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          priority TEXT NOT NULL DEFAULT 'medium',
          due_date INTEGER,
          planned_date INTEGER,
          deleted_at INTEGER,
          archived_at INTEGER,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          completed_at INTEGER
        )
      ''');
      database.execute('''
        CREATE TABLE task_history_events (
          id TEXT NOT NULL PRIMARY KEY,
          task_id TEXT NOT NULL,
          event_type TEXT NOT NULL,
          occurred_at INTEGER NOT NULL,
          previous_planned_date INTEGER,
          new_planned_date INTEGER,
          previous_due_date INTEGER,
          new_due_date INTEGER,
          previous_status TEXT,
          new_status TEXT
        )
      ''');
      database.execute(
        'CREATE INDEX idx_task_history_events_task_id ON task_history_events(task_id)',
      );
      database.execute(
        'CREATE INDEX idx_task_history_events_occurred_at ON task_history_events(occurred_at)',
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, planned_date, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'active-v5',
          'Existing active task',
          'pending',
          'medium',
          _dateSeconds(DateTime(2026, 10, 25)),
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 22, 9)),
        ],
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, archived_at, created_at, updated_at,
          completed_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'archived-v5',
          'Existing archived task',
          'completed',
          'high',
          _dateSeconds(DateTime(2026, 10, 27, 9)),
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 27, 9)),
          _dateSeconds(DateTime(2026, 10, 26, 9)),
        ],
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, deleted_at, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'deleted-v5',
          'Existing deleted task',
          'pending',
          'medium',
          _dateSeconds(DateTime(2026, 10, 26, 9)),
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 26, 9)),
        ],
      );
      for (final (String id, String eventType, DateTime occurredAt)
          in <(String, String, DateTime)>[
            ('created-v5', 'created', DateTime(2026, 10, 20, 9)),
            ('planned-v5-a', 'planned', DateTime(2026, 10, 21, 9)),
            ('planned-v5-b', 'planned', DateTime(2026, 10, 22, 9)),
          ]) {
        database.execute(
          '''
          INSERT INTO task_history_events (
            id, task_id, event_type, occurred_at, new_planned_date, new_status
          ) VALUES (?, ?, ?, ?, ?, ?)
          ''',
          <Object?>[
            id,
            'active-v5',
            eventType,
            _dateSeconds(occurredAt),
            eventType == 'planned'
                ? _dateSeconds(DateTime(2026, 10, 25))
                : null,
            eventType == 'created' ? 'pending' : null,
          ],
        );
      }
      database.execute('PRAGMA user_version = 5');
    },
  );
}

drift.QueryExecutor _versionFourDatabase() {
  return NativeDatabase.memory(
    setup: (database) {
      database.execute('''
        CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          priority TEXT NOT NULL DEFAULT 'medium',
          due_date INTEGER,
          planned_date INTEGER,
          deleted_at INTEGER,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          completed_at INTEGER
        )
      ''');
      database.execute('''
        CREATE TABLE task_history_events (
          id TEXT NOT NULL PRIMARY KEY,
          task_id TEXT NOT NULL,
          event_type TEXT NOT NULL,
          occurred_at INTEGER NOT NULL,
          previous_planned_date INTEGER,
          new_planned_date INTEGER,
          previous_due_date INTEGER,
          new_due_date INTEGER,
          previous_status TEXT,
          new_status TEXT
        )
      ''');
      database.execute(
        'CREATE INDEX idx_task_history_events_task_id ON task_history_events(task_id)',
      );
      database.execute(
        'CREATE INDEX idx_task_history_events_occurred_at ON task_history_events(occurred_at)',
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, created_at, updated_at, completed_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'completed-v4',
          'Completed task',
          'completed',
          'high',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 22, 12)),
          _dateSeconds(DateTime(2026, 10, 22, 12)),
        ],
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, deleted_at, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'deleted-v4',
          'Soft-deleted task',
          'pending',
          'medium',
          _dateSeconds(DateTime(2026, 10, 25, 9)),
          _dateSeconds(DateTime(2026, 10, 18, 9)),
          _dateSeconds(DateTime(2026, 10, 25, 8)),
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, previous_status, new_status
        ) VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'completed-v4-event',
          'completed-v4',
          'completed',
          _dateSeconds(DateTime(2026, 10, 22, 12)),
          'pending',
          'completed',
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, previous_status
        ) VALUES (?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'deleted-v4-event',
          'deleted-v4',
          'deleted',
          _dateSeconds(DateTime(2026, 10, 25, 9)),
          'pending',
        ],
      );
      database.execute('PRAGMA user_version = 4');
    },
  );
}

drift.QueryExecutor _versionThreeDatabase() {
  return NativeDatabase.memory(
    setup: (database) {
      database.execute('''
        CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          priority TEXT NOT NULL DEFAULT 'medium',
          due_date INTEGER,
          planned_date INTEGER,
          deleted_at INTEGER,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          completed_at INTEGER
        )
      ''');
      database.execute('''
        CREATE TABLE task_history_events (
          id TEXT NOT NULL PRIMARY KEY,
          task_id TEXT NOT NULL,
          event_type TEXT NOT NULL,
          occurred_at INTEGER NOT NULL,
          previous_planned_date INTEGER,
          new_planned_date INTEGER,
          previous_due_date INTEGER,
          new_due_date INTEGER,
          previous_status TEXT,
          new_status TEXT
        )
      ''');
      database.execute(
        'CREATE INDEX idx_task_history_events_task_id ON task_history_events(task_id)',
      );
      database.execute(
        'CREATE INDEX idx_task_history_events_occurred_at ON task_history_events(occurred_at)',
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'reopened-v3',
          'Previously completed task',
          'pending',
          'medium',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 23, 9)),
        ],
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'completed-v3',
          'Completed task missing marker',
          'completed',
          'medium',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 22, 12)),
        ],
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'active-v3',
          'Active task without completion history',
          'pending',
          'medium',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 24, 9)),
        ],
      );
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, deleted_at, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'deleted-reopened-v3',
          'Soft-deleted previously completed task',
          'pending',
          'medium',
          _dateSeconds(DateTime(2026, 10, 25, 9)),
          _dateSeconds(DateTime(2026, 10, 18, 9)),
          _dateSeconds(DateTime(2026, 10, 25, 8)),
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, previous_planned_date,
          new_planned_date, previous_due_date, new_due_date, previous_status,
          new_status
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'reopened-v3-completed',
          'reopened-v3',
          'completed',
          _dateSeconds(DateTime(2026, 10, 21, 10)),
          _dateSeconds(DateTime(2026, 10, 20)),
          _dateSeconds(DateTime(2026, 10, 21)),
          _dateSeconds(DateTime(2026, 10, 30)),
          _dateSeconds(DateTime(2026, 10, 31)),
          'pending',
          'completed',
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, previous_status, new_status
        ) VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'reopened-v3-reopened',
          'reopened-v3',
          'reopened',
          _dateSeconds(DateTime(2026, 10, 22, 10)),
          'completed',
          'pending',
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, new_status
        ) VALUES (?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'active-v3-created',
          'active-v3',
          'created',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          'pending',
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, new_status
        ) VALUES (?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'completed-v3-created',
          'completed-v3',
          'created',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          'pending',
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, previous_status, new_status
        ) VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'deleted-reopened-v3-completed',
          'deleted-reopened-v3',
          'completed',
          _dateSeconds(DateTime(2026, 10, 19, 10)),
          'pending',
          'completed',
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, previous_status
        ) VALUES (?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'deleted-reopened-v3-deleted',
          'deleted-reopened-v3',
          'deleted',
          _dateSeconds(DateTime(2026, 10, 25, 9)),
          'pending',
        ],
      );
      database.execute('PRAGMA user_version = 3');
    },
  );
}

drift.QueryExecutor _versionOneDatabase() {
  return NativeDatabase.memory(
    setup: (database) {
      database.execute('''
        CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          priority TEXT NOT NULL DEFAULT 'medium',
          due_date INTEGER,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          completed_at INTEGER
        )
      ''');
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, due_date, created_at, updated_at,
          completed_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'legacy-v1',
          'Completed legacy task',
          'completed',
          'high',
          _dateSeconds(DateTime(2026, 12, 31)),
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 25, 16)),
          _dateSeconds(DateTime(2026, 10, 25, 16)),
        ],
      );
      database.execute('PRAGMA user_version = 1');
    },
  );
}

drift.QueryExecutor _versionTwoDatabase() {
  return NativeDatabase.memory(
    setup: (database) {
      database.execute('''
        CREATE TABLE tasks (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          priority TEXT NOT NULL DEFAULT 'medium',
          due_date INTEGER,
          planned_date INTEGER,
          deleted_at INTEGER,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          completed_at INTEGER
        )
      ''');
      database.execute('''
        CREATE TABLE task_history_events (
          id TEXT NOT NULL PRIMARY KEY,
          task_id TEXT NOT NULL,
          event_type TEXT NOT NULL,
          occurred_at INTEGER NOT NULL,
          previous_planned_date INTEGER,
          new_planned_date INTEGER,
          previous_due_date INTEGER,
          new_due_date INTEGER,
          previous_status TEXT,
          new_status TEXT
        )
      ''');
      database.execute(
        '''
        INSERT INTO tasks (
          id, title, status, priority, due_date, planned_date, created_at,
          updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'legacy-v2',
          'Planned legacy task',
          'pending',
          'medium',
          _dateSeconds(DateTime(2026, 11, 2)),
          _dateSeconds(DateTime(2026, 10, 26)),
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 20, 9)),
        ],
      );
      database.execute(
        '''
        INSERT INTO task_history_events (
          id, task_id, event_type, occurred_at, new_planned_date, new_due_date
        ) VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[
          'legacy-v2-event',
          'legacy-v2',
          'planned',
          _dateSeconds(DateTime(2026, 10, 20, 9)),
          _dateSeconds(DateTime(2026, 10, 26)),
          _dateSeconds(DateTime(2026, 11, 2)),
        ],
      );
      database.execute('PRAGMA user_version = 2');
    },
  );
}

Future<void> _expectHistoryIndexes(AppDatabase database) async {
  final List<String> indexes = await database
      .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
      .map((row) => row.read<String>('name'))
      .get();

  expect(indexes, contains('idx_task_history_events_task_id'));
  expect(indexes, contains('idx_task_history_events_occurred_at'));
  expect(indexes, contains('idx_tasks_goal_id'));
  expect(indexes, contains('idx_goal_history_events_goal_id'));
  expect(indexes, contains('idx_goal_history_events_occurred_at'));
  expect(indexes, contains('idx_reminder_check_in_records_state'));
}

int _dateSeconds(DateTime date) => date.millisecondsSinceEpoch ~/ 1000;

typedef _HistorySnapshot = ({
  String id,
  String taskId,
  TaskHistoryEventType eventType,
  DateTime occurredAt,
  DateTime? previousPlannedDate,
  DateTime? newPlannedDate,
  DateTime? previousDueDate,
  DateTime? newDueDate,
  String? previousStatus,
  String? newStatus,
});

_HistorySnapshot _historySnapshot(TaskHistoryEvent event) => (
  id: event.id,
  taskId: event.taskId,
  eventType: event.eventType,
  occurredAt: event.occurredAt,
  previousPlannedDate: event.previousPlannedDate,
  newPlannedDate: event.newPlannedDate,
  previousDueDate: event.previousDueDate,
  newDueDate: event.newDueDate,
  previousStatus: event.previousStatus,
  newStatus: event.newStatus,
);
