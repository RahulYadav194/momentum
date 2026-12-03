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

      expect(database.schemaVersion, 6);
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

  test('fresh databases have the current schema and history indexes', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    expect(database.schemaVersion, 6);
    expect(await database.select(database.tasks).get(), isEmpty);
    expect(await database.select(database.goals).get(), isEmpty);
    expect(await database.select(database.taskHistoryEvents).get(), isEmpty);
    expect(await database.select(database.goalHistoryEvents).get(), isEmpty);
    await _expectHistoryIndexes(database);
  });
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
