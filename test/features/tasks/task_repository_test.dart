import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart'
    hide Task, TaskHistoryEvent;
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/reminders/application/reminder_execution_diagnostics.dart';
import 'package:momentum/features/reminders/data/drift_reminder_execution_diagnostic_store.dart';
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late DriftTaskRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftTaskRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  group('create', () {
    test(
      'task creation and diagnostic writes share a WAL database safely',
      () async {
        final Directory directory = await Directory.systemTemp.createTemp(
          'momentum-task-diagnostic-',
        );
        final File file = File(p.join(directory.path, 'momentum.sqlite'));
        QueryExecutor executor() => NativeDatabase(
          file,
          setup: (database) {
            database.execute('PRAGMA journal_mode = WAL');
            database.execute('PRAGMA busy_timeout = 5000');
          },
        );
        final AppDatabase taskDatabase = AppDatabase(executor());
        final AppDatabase diagnosticDatabase = AppDatabase(executor());
        final DriftTaskRepository taskRepository = DriftTaskRepository(
          taskDatabase,
        );
        final DriftReminderExecutionDiagnosticStore diagnosticStore =
            DriftReminderExecutionDiagnosticStore(diagnosticDatabase);
        try {
          final journalMode = await taskDatabase
              .customSelect('PRAGMA journal_mode')
              .getSingle();
          expect(journalMode.read<String>('journal_mode'), 'wal');
          final DateTime now = DateTime.now().toUtc();
          final List<Future<Object?>> operations = <Future<Object?>>[
            taskRepository.create(
              const TaskDraft(title: 'Concurrency test task'),
            ),
            for (int index = 0; index < 20; index++)
              diagnosticStore.record(
                ReminderExecutionDiagnosticEvent(
                  executionId: 'concurrency-test-$index',
                  opportunityKey:
                      'momentum.reminder.2026-12-20.afternoon_progress',
                  type: ReminderExecutionDiagnosticType.workerEntered,
                  occurredAtUtc: now,
                  localDateKey: '2026-12-20',
                  windowId: 'afternoon_progress',
                  scheduledStartUtcMs: now.millisecondsSinceEpoch,
                  originalExpiryUtcMs: now
                      .add(const Duration(minutes: 15))
                      .millisecondsSinceEpoch,
                ),
              ),
          ];

          await Future.wait<Object?>(operations);

          final List<Task> tasks = await taskRepository.getAll();
          final List<ReminderExecutionDiagnosticEvent> events =
              await diagnosticStore.getForOpportunity(
                localDateKey: '2026-12-20',
                windowId: 'afternoon_progress',
              );
          expect(
            tasks.where((task) => task.title == 'Concurrency test task'),
            hasLength(1),
          );
          expect(events, hasLength(20));
        } finally {
          await taskDatabase.close();
          await diagnosticDatabase.close();
          await directory.delete(recursive: true);
        }
      },
    );

    test('creates a task with normalized title and defaults', () async {
      final Task task = await repository.create(
        const TaskDraft(title: '  Buy groceries  '),
      );

      expect(task.title, 'Buy groceries');
      expect(task.status, TaskStatus.pending);
      expect(task.priority, TaskPriority.medium);
      expect(task.description, isNull);
      expect(task.dueDate, isNull);
      expect(task.completedAt, isNull);
      expect(task.createdAt, isNotNull);
      expect(task.updatedAt, task.createdAt);
    });

    test('creates a task with all optional fields', () async {
      final DateTime dueDate = DateTime(2026, 12, 25);
      final DateTime plannedDate = DateTime(2026, 12, 20);
      final Task task = await repository.create(
        TaskDraft(
          title: 'Plan holiday',
          description: '  Book flights  ',
          priority: TaskPriority.high,
          dueDate: dueDate,
          plannedDate: plannedDate,
        ),
      );

      expect(task.title, 'Plan holiday');
      expect(task.description, 'Book flights');
      expect(task.priority, TaskPriority.high);
      expect(task.dueDate, dueDate);
      expect(task.plannedDate, plannedDate);
    });

    test('rejects an empty title', () async {
      expect(
        () => repository.create(const TaskDraft(title: '')),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a whitespace-only title', () async {
      expect(
        () => repository.create(const TaskDraft(title: '   ')),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('trims surrounding whitespace from the description', () async {
      final Task task = await repository.create(
        const TaskDraft(title: 'Task', description: '  spaced  '),
      );

      expect(task.description, 'spaced');
    });

    test('converts a blank description to null', () async {
      final Task task = await repository.create(
        const TaskDraft(title: 'Task', description: '   '),
      );

      expect(task.description, isNull);
    });
  });

  group('getById', () {
    test('returns the task when it exists', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Find me'),
      );

      final Task? found = await repository.getById(created.id);

      expect(found, isNotNull);
      expect(found!.id, created.id);
      expect(found.title, 'Find me');
    });

    test('returns null for a nonexistent id', () async {
      final Task? found = await repository.getById('does-not-exist');

      expect(found, isNull);
    });
  });

  group('getAll and watchAll', () {
    test('returns tasks newest first', () async {
      final Task first = await repository.create(
        const TaskDraft(title: 'First'),
      );
      // Ensure a distinct creation time at second-level precision (Drift
      // stores DateTime as Unix seconds).
      await Future<void>.delayed(const Duration(seconds: 1, milliseconds: 100));
      final Task second = await repository.create(
        const TaskDraft(title: 'Second'),
      );

      final List<Task> tasks = await repository.getAll();

      expect(tasks, hasLength(2));
      expect(tasks.first.id, second.id);
      expect(tasks.last.id, first.id);
    });

    test('watchAll emits updates when a task is added', () async {
      final List<List<Task>> emissions = <List<Task>>[];
      final StreamSubscription<List<Task>> subscription = repository
          .watchAll()
          .listen(emissions.add);

      await repository.create(const TaskDraft(title: 'Streamed'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(emissions, isNotEmpty);
      expect(emissions.last, hasLength(1));
      expect(emissions.last.single.title, 'Streamed');

      await subscription.cancel();
    });
  });

  group('update', () {
    test('updates the title and trims it', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Original'),
      );

      final Task updated = await repository.update(
        created.id,
        const TaskUpdate(title: '  Renamed  '),
      );

      expect(updated.title, 'Renamed');
      expect(
        updated.updatedAt.isAfter(created.updatedAt) ||
            updated.updatedAt == created.updatedAt,
        isTrue,
      );
    });

    test('rejects an empty updated title', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Original'),
      );

      expect(
        () => repository.update(created.id, const TaskUpdate(title: '')),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('updates priority and due date', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Task'),
      );
      final DateTime dueDate = DateTime(2026, 12, 31);

      final Task updated = await repository.update(
        created.id,
        TaskUpdate(priority: TaskPriority.high, dueDate: dueDate),
      );

      expect(updated.priority, TaskPriority.high);
      expect(updated.dueDate, dueDate);
    });

    test('updates planned date without changing due date', () async {
      final DateTime originalPlan = DateTime(2026, 12, 20);
      final DateTime dueDate = DateTime(2026, 12, 31);
      final Task created = await repository.create(
        TaskDraft(title: 'Task', plannedDate: originalPlan, dueDate: dueDate),
      );
      final DateTime newPlan = DateTime(2026, 12, 22);

      final Task updated = await repository.update(
        created.id,
        TaskUpdate(plannedDate: newPlan),
      );
      final Task? persisted = await repository.getById(created.id);

      expect(updated.plannedDate, newPlan);
      expect(persisted!.plannedDate, newPlan);
      expect(updated.dueDate, dueDate);
      expect(persisted.dueDate, dueDate);
    });

    test('rejects detail changes after completion and reopening', () async {
      final DateTime dueDate = DateTime(2026, 12, 31);
      final DateTime plannedDate = DateTime(2026, 12, 20);
      final Task created = await repository.create(
        TaskDraft(
          title: 'Locked task',
          description: 'Original description',
          priority: TaskPriority.medium,
          dueDate: dueDate,
          plannedDate: plannedDate,
        ),
      );
      await repository.complete(created.id);
      final List<TaskUpdate> updates = <TaskUpdate>[
        TaskUpdate(title: 'Changed title'),
        TaskUpdate(description: 'Changed description'),
        TaskUpdate(clearDescription: true),
        TaskUpdate(priority: TaskPriority.high),
        TaskUpdate(dueDate: DateTime(2027, 1, 1)),
        TaskUpdate(clearDueDate: true),
        TaskUpdate(plannedDate: DateTime(2026, 12, 21)),
        TaskUpdate(clearPlannedDate: true),
      ];

      for (final TaskUpdate update in updates) {
        await expectLater(
          repository.update(created.id, update),
          throwsA(isA<StateError>()),
        );
      }

      await repository.reopen(created.id);
      final Task reopened = (await repository.getById(created.id))!;
      expect(reopened.areDetailsLocked, isTrue);
      final List<String> historyIdsAfterReopening =
          (await repository.getHistoryForTask(
            created.id,
          )).map((TaskHistoryEvent event) => event.id).toList();
      for (final TaskUpdate update in updates) {
        await expectLater(
          repository.update(created.id, update),
          throwsA(isA<StateError>()),
        );
      }

      final Task persisted = (await repository.getById(created.id))!;
      expect(persisted.title, 'Locked task');
      expect(persisted.description, 'Original description');
      expect(persisted.priority, TaskPriority.medium);
      expect(persisted.dueDate, dueDate);
      expect(persisted.plannedDate, plannedDate);
      final List<TaskHistoryEvent> history = await repository.getHistoryForTask(
        created.id,
      );
      expect(
        history.map((TaskHistoryEvent event) => event.id),
        unorderedEquals(historyIdsAfterReopening),
      );
      expect(
        history.map((TaskHistoryEvent event) => event.eventType),
        unorderedEquals(<TaskHistoryEventType>[
          TaskHistoryEventType.created,
          TaskHistoryEventType.completed,
          TaskHistoryEventType.reopened,
        ]),
      );
      expect(
        history
            .singleWhere(
              (TaskHistoryEvent event) =>
                  event.eventType == TaskHistoryEventType.created,
            )
            .newPlannedDate,
        plannedDate,
      );
    });

    test(
      'rejects detail changes in the same update that completes a task',
      () async {
        final Task created = await repository.create(
          const TaskDraft(title: 'Active task'),
        );

        await expectLater(
          repository.update(
            created.id,
            const TaskUpdate(
              title: 'Changed and completed',
              status: TaskStatus.completed,
            ),
          ),
          throwsA(isA<StateError>()),
        );
        expect((await repository.getById(created.id))!.isCompleted, isFalse);
      },
    );

    test('generic updates cannot complete or reopen a task', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Use lifecycle methods'),
      );

      await expectLater(
        repository.update(
          created.id,
          const TaskUpdate(status: TaskStatus.completed),
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        (await repository.getById(created.id))!.status,
        TaskStatus.pending,
      );
      expect(await repository.getHistoryForTask(created.id), hasLength(1));

      final Task completed = await repository.complete(created.id);
      final DateTime originalCompletedAt = completed.completedAt!;
      await expectLater(
        repository.update(
          created.id,
          const TaskUpdate(status: TaskStatus.pending),
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        (await repository.getById(created.id))!.status,
        TaskStatus.completed,
      );

      final Task reopened = await repository.reopen(created.id);
      expect(reopened.status, TaskStatus.pending);
      expect(reopened.completedAt, originalCompletedAt);
      final Task completedAgain = await repository.complete(created.id);
      expect(completedAgain.completedAt, originalCompletedAt);
      expect(
        (await repository.complete(created.id)).completedAt,
        originalCompletedAt,
      );
      expect(
        (await repository.reopen(created.id)).completedAt,
        originalCompletedAt,
      );

      final List<TaskHistoryEvent> history = await repository.getHistoryForTask(
        created.id,
      );
      expect(
        history.map((TaskHistoryEvent event) => event.eventType),
        <TaskHistoryEventType>[
          TaskHistoryEventType.created,
          TaskHistoryEventType.completed,
          TaskHistoryEventType.reopened,
          TaskHistoryEventType.completed,
          TaskHistoryEventType.reopened,
        ],
      );
    });

    test('a soft-deleted task remains unavailable to update', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Deleted task'),
      );
      await repository.delete(created.id);

      await expectLater(
        repository.update(created.id, const TaskUpdate(title: 'Changed')),
        throwsA(isA<StateError>()),
      );
      expect(
        (await repository.getHistoryForTask(created.id)).last.eventType,
        TaskHistoryEventType.deleted,
      );
    });

    test('clears the description with the flag', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Task', description: 'Has a description'),
      );

      final Task updated = await repository.update(
        created.id,
        const TaskUpdate(clearDescription: true),
      );

      expect(updated.description, isNull);
    });

    test('clears the due date with the flag', () async {
      final Task created = await repository.create(
        TaskDraft(title: 'Task', dueDate: DateTime(2026, 12, 31)),
      );

      final Task updated = await repository.update(
        created.id,
        const TaskUpdate(clearDueDate: true),
      );

      expect(updated.dueDate, isNull);
    });

    test('throws StateError for a nonexistent id', () async {
      expect(
        () => repository.update('missing', const TaskUpdate(title: 'X')),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('delete', () {
    test('deletes an existing task', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Delete me'),
      );

      final bool deleted = await repository.delete(created.id);

      expect(deleted, isTrue);
      expect(await repository.getById(created.id), isNull);
    });

    test('returns false for a nonexistent id', () async {
      final bool deleted = await repository.delete('missing');

      expect(deleted, isFalse);
    });
  });

  group('complete and reopen', () {
    test('complete sets status and completedAt', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Finish me'),
      );

      final Task completed = await repository.complete(created.id);

      expect(completed.isCompleted, isTrue);
      expect(completed.completedAt, isNotNull);
      expect(completed.areDetailsLocked, isTrue);
      expect(
        completed.updatedAt.isAfter(created.updatedAt) ||
            completed.updatedAt == created.updatedAt,
        isTrue,
      );
    });

    test('reopen retains the completion marker and resets status', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Reopen me'),
      );
      final Task completed = await repository.complete(created.id);

      final Task reopened = await repository.reopen(created.id);

      expect(reopened.isCompleted, isFalse);
      expect(reopened.completedAt, completed.completedAt);
      expect(reopened.areDetailsLocked, isTrue);
      expect(reopened.status, TaskStatus.pending);
    });

    test('re-completion preserves the original completion timestamp', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Keep first completion'),
      );
      final Task firstCompletion = await repository.complete(created.id);
      final DateTime originalCompletedAt = firstCompletion.completedAt!;
      expect(firstCompletion.areDetailsLocked, isTrue);

      await Future<void>.delayed(const Duration(seconds: 1, milliseconds: 100));
      final Task reopened = await repository.reopen(created.id);
      expect(reopened.completedAt, originalCompletedAt);
      expect(reopened.areDetailsLocked, isTrue);

      final Task completedAgain = await repository.complete(created.id);
      expect(completedAgain.isCompleted, isTrue);
      expect(completedAgain.completedAt, originalCompletedAt);
      expect(completedAgain.areDetailsLocked, isTrue);

      final Task repeatedCompletion = await repository.complete(created.id);
      expect(repeatedCompletion.completedAt, originalCompletedAt);
      final List<TaskHistoryEvent> history = await repository.getHistoryForTask(
        created.id,
      );
      expect(
        history.where(
          (TaskHistoryEvent event) =>
              event.eventType == TaskHistoryEventType.completed,
        ),
        hasLength(2),
      );
    });

    test(
      'repeating complete and reopen preserves the requested state',
      () async {
        final Task created = await repository.create(
          const TaskDraft(title: 'Repeat transitions'),
        );

        final Task completed = await repository.complete(created.id);
        final Task completedAgain = await repository.complete(created.id);
        expect(completed.isCompleted, isTrue);
        expect(completedAgain.isCompleted, isTrue);
        expect(completedAgain.completedAt, isNotNull);

        final Task reopened = await repository.reopen(created.id);
        final Task reopenedAgain = await repository.reopen(created.id);
        expect(reopened.isCompleted, isFalse);
        expect(reopened.completedAt, isNotNull);
        expect(reopened.areDetailsLocked, isTrue);
        expect(reopenedAgain.status, TaskStatus.pending);
        expect(reopenedAgain.completedAt, isNotNull);
      },
    );

    test('complete throws StateError for a nonexistent id', () async {
      expect(() => repository.complete('missing'), throwsA(isA<StateError>()));
    });

    test('reopen throws StateError for a nonexistent id', () async {
      expect(() => repository.reopen('missing'), throwsA(isA<StateError>()));
    });

    test('watchById emits the updated task after completion', () async {
      final Task created = await repository.create(
        const TaskDraft(title: 'Watch me'),
      );

      final List<Task?> emissions = <Task?>[];
      final StreamSubscription<Task?> subscription = repository
          .watchById(created.id)
          .listen(emissions.add);

      await repository.complete(created.id);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(emissions, isNotEmpty);
      expect(emissions.last, isNotNull);
      expect(emissions.last!.isCompleted, isTrue);

      await subscription.cancel();
    });
  });
}
