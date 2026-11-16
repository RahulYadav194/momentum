import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart'
    hide Task, TaskHistoryEvent;
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/core/database/tables/tasks.dart' as tables;
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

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

  test('create with planned date records only the created event', () async {
    final planned = DateTime(2026, 10, 27);
    final task = await repository.create(
      TaskDraft(title: 'Plan', plannedDate: planned),
    );
    final history = await repository.getHistoryForTask(task.id);
    expect(history, hasLength(1));
    expect(history.single.eventType, TaskHistoryEventType.created);
    expect(history.single.newPlannedDate, planned);
  });

  test('create without planned date records only created event', () async {
    final task = await repository.create(const TaskDraft(title: 'No plan'));
    final history = await repository.getHistoryForTask(task.id);
    expect(history.length, 1);
    expect(history.single.eventType, TaskHistoryEventType.created);
  });

  test(
    'assigning a plan date after creation records one planning event',
    () async {
      final Task task = await repository.create(
        const TaskDraft(title: 'Plan later'),
      );
      final DateTime planned = DateTime(2026, 10, 27);

      await Future.wait(
        List<Future<Task>>.generate(
          8,
          (_) => repository.update(task.id, TaskUpdate(plannedDate: planned)),
        ),
      );

      final List<TaskHistoryEvent> history = await repository.getHistoryForTask(
        task.id,
      );
      expect(
        history.map((TaskHistoryEvent event) => event.eventType),
        unorderedEquals(<TaskHistoryEventType>[
          TaskHistoryEventType.created,
          TaskHistoryEventType.planned,
        ]),
      );
      final TaskHistoryEvent plannedEvent = history.singleWhere(
        (TaskHistoryEvent event) =>
            event.eventType == TaskHistoryEventType.planned,
      );
      expect(plannedEvent.previousPlannedDate, isNull);
      expect(plannedEvent.newPlannedDate, planned);

      await repository.update(
        task.id,
        TaskUpdate(plannedDate: planned.add(const Duration(days: 1))),
      );
      final List<TaskHistoryEvent> afterReschedule = await repository
          .getHistoryForTask(task.id);
      expect(
        afterReschedule.where(
          (TaskHistoryEvent event) =>
              event.eventType == TaskHistoryEventType.planned,
        ),
        hasLength(1),
      );
      expect(
        afterReschedule.where(
          (TaskHistoryEvent event) =>
              event.eventType == TaskHistoryEventType.rescheduled,
        ),
        hasLength(1),
      );
    },
  );

  test(
    'history projection resolves current titles for retained task records',
    () async {
      final Task active = await repository.create(
        TaskDraft(
          title: 'Original active title',
          plannedDate: DateTime(2026, 10, 27),
        ),
      );
      final Task softDeleted = await repository.create(
        const TaskDraft(title: 'Soft-deleted title'),
      );
      await repository.delete(softDeleted.id);
      final Task archived = await repository.create(
        const TaskDraft(title: 'Archived title'),
      );
      await repository.complete(archived.id);
      await repository.archive(archived.id);
      final Task removedRecord = await repository.create(
        const TaskDraft(title: 'Missing record title'),
      );
      await (database.delete(
        database.tasks,
      )..where((tables.Tasks row) => row.id.equals(removedRecord.id))).go();

      final List<TaskHistoryEvent> historyBeforeRename = await repository
          .getAllHistory();
      final StreamIterator<List<TaskHistoryEntry>> historyStream =
          StreamIterator(repository.watchAllHistoryWithTaskTitles());
      expect(await historyStream.moveNext(), isTrue);
      expect(
        historyStream.current
            .where((TaskHistoryEntry entry) => entry.event.taskId == active.id)
            .map((TaskHistoryEntry entry) => entry.taskTitle),
        everyElement('Original active title'),
      );

      await repository.update(
        active.id,
        const TaskUpdate(title: 'Current active title'),
      );
      expect(
        await historyStream.moveNext().timeout(const Duration(seconds: 2)),
        isTrue,
      );
      final List<TaskHistoryEntry> entries = historyStream.current;
      await historyStream.cancel();

      final List<TaskHistoryEvent> historyAfterRename = await repository
          .getAllHistory();

      expect(
        historyAfterRename.map(_historyPayload),
        orderedEquals(historyBeforeRename.map(_historyPayload)),
      );
      final Map<String, _HistoryPayload> payloadById =
          <String, _HistoryPayload>{
            for (final TaskHistoryEvent event in historyAfterRename)
              event.id: _historyPayload(event),
          };
      expect(entries, hasLength(historyAfterRename.length));
      for (final TaskHistoryEntry entry in entries) {
        expect(_historyPayload(entry.event), payloadById[entry.event.id]);
      }
      expect(
        entries
            .where((TaskHistoryEntry entry) => entry.event.taskId == active.id)
            .map((TaskHistoryEntry entry) => entry.taskTitle),
        everyElement('Current active title'),
      );
      expect(
        entries
            .where(
              (TaskHistoryEntry entry) => entry.event.taskId == softDeleted.id,
            )
            .map((TaskHistoryEntry entry) => entry.taskTitle),
        everyElement('Soft-deleted title'),
      );
      expect(
        entries
            .where(
              (TaskHistoryEntry entry) => entry.event.taskId == archived.id,
            )
            .map((TaskHistoryEntry entry) => entry.taskTitle),
        everyElement('Archived title'),
      );
      expect(
        entries
            .where(
              (TaskHistoryEntry entry) =>
                  entry.event.taskId == removedRecord.id,
            )
            .map((TaskHistoryEntry entry) => entry.taskTitle),
        everyElement(isNull),
      );
      expect(
        (await repository.getAll()).map((Task task) => task.id).toSet(),
        unorderedEquals(<String>[active.id]),
      );

      for (int index = 1; index < entries.length; index++) {
        expect(
          entries[index].event.occurredAt.isBefore(
            entries[index - 1].event.occurredAt,
          ),
          isFalse,
        );
      }
    },
  );

  test('multiple reschedules retain events and id', () async {
    final task = await repository.create(
      TaskDraft(title: 'R', plannedDate: DateTime(2026, 10, 26)),
    );
    final id = task.id;
    await repository.update(
      id,
      TaskUpdate(plannedDate: DateTime(2026, 10, 27)),
    );
    await repository.update(
      id,
      TaskUpdate(plannedDate: DateTime(2026, 10, 28)),
    );
    final updated = await repository.getById(id);
    expect(updated!.plannedDate, DateTime(2026, 10, 28));
    final history = await repository.getHistoryForTask(id);
    final reschedules = history
        .where((e) => e.eventType == TaskHistoryEventType.rescheduled)
        .toList();
    expect(reschedules.length, 2);
  });

  test('unchanged planned date does not create event', () async {
    final task = await repository.create(
      TaskDraft(title: 'U', plannedDate: DateTime(2026, 10, 26)),
    );
    await repository.update(
      task.id,
      TaskUpdate(plannedDate: DateTime(2026, 10, 26)),
    );
    final history = await repository.getHistoryForTask(task.id);
    expect(
      history
          .where((e) => e.eventType == TaskHistoryEventType.rescheduled)
          .length,
      0,
    );
  });

  test(
    'planned date changes preserve the deadline and record history',
    () async {
      final oldPlan = DateTime(2026, 10, 26);
      final newPlan = DateTime(2026, 10, 28);
      final dueDate = DateTime(2026, 11, 2);
      final task = await repository.create(
        TaskDraft(
          title: 'Independent dates',
          plannedDate: oldPlan,
          dueDate: dueDate,
        ),
      );

      final updated = await repository.update(
        task.id,
        TaskUpdate(plannedDate: newPlan),
      );
      final history = await repository.getHistoryForTask(task.id);
      final rescheduled = history
          .where((event) => event.eventType == TaskHistoryEventType.rescheduled)
          .single;

      expect(updated.plannedDate, newPlan);
      expect(updated.dueDate, dueDate);
      expect(rescheduled.previousPlannedDate, oldPlan);
      expect(rescheduled.newPlannedDate, newPlan);
      expect(rescheduled.previousDueDate, isNull);
      expect(rescheduled.newDueDate, isNull);
    },
  );

  test(
    'clearing planned date preserves deadline and records history',
    () async {
      final plannedDate = DateTime(2026, 10, 26);
      final dueDate = DateTime(2026, 11, 2);
      final task = await repository.create(
        TaskDraft(
          title: 'Clear plan',
          plannedDate: plannedDate,
          dueDate: dueDate,
        ),
      );

      final updated = await repository.update(
        task.id,
        const TaskUpdate(clearPlannedDate: true),
      );
      final history = await repository.getHistoryForTask(task.id);
      final rescheduled = history
          .where((event) => event.eventType == TaskHistoryEventType.rescheduled)
          .single;

      expect(updated.plannedDate, isNull);
      expect(updated.dueDate, dueDate);
      expect(rescheduled.previousPlannedDate, plannedDate);
      expect(rescheduled.newPlannedDate, isNull);
      expect(rescheduled.previousDueDate, isNull);
      expect(rescheduled.newDueDate, isNull);
    },
  );

  test('deadline change records previous and new', () async {
    final task = await repository.create(
      TaskDraft(title: 'D', dueDate: DateTime(2026, 10, 26)),
    );
    await repository.update(
      task.id,
      TaskUpdate(dueDate: DateTime(2026, 10, 30)),
    );
    final history = await repository.getHistoryForTask(task.id);
    final dc = history
        .where((e) => e.eventType == TaskHistoryEventType.deadlineChanged)
        .single;
    expect(dc.previousDueDate, DateTime(2026, 10, 26));
    expect(dc.newDueDate, DateTime(2026, 10, 30));
  });

  test('complete and reopen preserve history', () async {
    final task = await repository.create(TaskDraft(title: 'C'));
    await repository.complete(task.id);
    await repository.reopen(task.id);
    final history = await repository.getHistoryForTask(task.id);
    expect(
      history.map((e) => e.eventType),
      contains(TaskHistoryEventType.completed),
    );
    expect(
      history.map((e) => e.eventType),
      contains(TaskHistoryEventType.reopened),
    );
  });

  test(
    'repeated completion and reopening only record real transitions',
    () async {
      final task = await repository.create(TaskDraft(title: 'Idempotent'));

      await repository.complete(task.id);
      await repository.complete(task.id);
      await repository.reopen(task.id);
      await repository.reopen(task.id);

      final events = await repository.getHistoryForTask(task.id);
      expect(
        events.where(
          (event) => event.eventType == TaskHistoryEventType.completed,
        ),
        hasLength(1),
      );
      expect(
        events.where(
          (event) => event.eventType == TaskHistoryEventType.reopened,
        ),
        hasLength(1),
      );
    },
  );

  test('complete reopen complete records three genuine transitions', () async {
    final task = await repository.create(TaskDraft(title: 'Lifecycle'));

    await repository.complete(task.id);
    await repository.reopen(task.id);
    final completed = await repository.complete(task.id);

    expect(completed.status, TaskStatus.completed);
    final events = await repository.getHistoryForTask(task.id);
    final completions = events
        .where((event) => event.eventType == TaskHistoryEventType.completed)
        .toList();
    final reopenings = events
        .where((event) => event.eventType == TaskHistoryEventType.reopened)
        .toList();
    expect(completions, hasLength(2));
    expect(reopenings, hasLength(1));
    expect(
      completions.map((event) => (event.previousStatus, event.newStatus)),
      everyElement(('pending', 'completed')),
    );
    expect(reopenings.single.previousStatus, 'completed');
    expect(reopenings.single.newStatus, 'pending');
  });

  test(
    'overlapping duplicate transitions create only one event each',
    () async {
      final task = await repository.create(TaskDraft(title: 'Concurrent'));

      await Future.wait(
        List<Future<void>>.generate(8, (_) async {
          await repository.complete(task.id);
        }),
      );
      await Future.wait(
        List<Future<void>>.generate(8, (_) async {
          await repository.reopen(task.id);
        }),
      );

      final events = await repository.getHistoryForTask(task.id);
      expect(
        events.where(
          (event) => event.eventType == TaskHistoryEventType.completed,
        ),
        hasLength(1),
      );
      expect(
        events.where(
          (event) => event.eventType == TaskHistoryEventType.reopened,
        ),
        hasLength(1),
      );
      expect((await repository.getById(task.id))!.status, TaskStatus.pending);
    },
  );

  group('archive', () {
    test(
      'archives completed tasks without altering completion history',
      () async {
        final DateTime plannedDate = DateTime(2026, 10, 27);
        final DateTime dueDate = DateTime(2026, 10, 30);
        final task = await repository.create(
          TaskDraft(
            title: 'Archive me',
            plannedDate: plannedDate,
            dueDate: dueDate,
          ),
        );
        await repository.complete(task.id);
        final Task completed = (await repository.getById(task.id))!;
        final DateTime persistedCompletedAt =
            (await (database.select(database.tasks)
                      ..where((tables.Tasks row) => row.id.equals(task.id)))
                    .getSingle())
                .completedAt!;
        final List<TaskHistoryEvent> before = await repository
            .getHistoryForTask(task.id);

        final Task archived = await repository.archive(task.id);
        final List<TaskHistoryEvent> after = await repository.getHistoryForTask(
          task.id,
        );

        expect(archived.isArchived, isTrue);
        expect(archived.status, TaskStatus.completed);
        expect(completed.completedAt, persistedCompletedAt);
        expect(archived.completedAt, persistedCompletedAt);
        expect(archived.createdAt, completed.createdAt);
        expect(archived.plannedDate, plannedDate);
        expect(archived.dueDate, dueDate);
        expect(
          after.take(before.length).map((event) => event.id),
          before.map((event) => event.id),
        );
        expect(
          after.where(
            (event) => event.eventType == TaskHistoryEventType.completed,
          ),
          hasLength(1),
        );
        final TaskHistoryEvent archiveEvent = after.last;
        expect(archiveEvent.eventType, TaskHistoryEventType.archived);
        expect(archiveEvent.previousStatus, 'completed');
        expect(archiveEvent.newStatus, 'completed');
        expect(
          (await repository.getAll()).where((Task item) => item.id == task.id),
          isEmpty,
        );
        expect(await repository.getById(task.id), archived);
        expect(await repository.watchAll().first, isEmpty);
        final List<TaskHistoryEntry> historyEntries = await repository
            .watchAllHistoryWithTaskTitles()
            .first;
        expect(
          historyEntries.every(
            (TaskHistoryEntry entry) => entry.taskTitle == archived.title,
          ),
          isTrue,
        );
        await expectLater(
          repository.update(task.id, const TaskUpdate(title: 'Changed')),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'active tasks cannot be archived and history stays unchanged',
      () async {
        final task = await repository.create(const TaskDraft(title: 'Active'));
        final List<TaskHistoryEvent> before = await repository
            .getHistoryForTask(task.id);

        await expectLater(
          repository.archive(task.id),
          throwsA(isA<StateError>()),
        );

        final List<TaskHistoryEvent> after = await repository.getHistoryForTask(
          task.id,
        );
        expect(after.map((event) => event.id), before.map((event) => event.id));
        expect(
          after.map((event) => event.eventType),
          before.map((event) => event.eventType),
        );
        expect((await repository.getById(task.id))!.isArchived, isFalse);
      },
    );

    test('overlapping archive calls append one archive event', () async {
      final task = await repository.create(
        const TaskDraft(title: 'Concurrent archive'),
      );
      await repository.complete(task.id);

      final List<Task> archivedTasks = await Future.wait(
        List<Future<Task>>.generate(8, (_) => repository.archive(task.id)),
      );
      final List<TaskHistoryEvent> events = await repository.getHistoryForTask(
        task.id,
      );

      expect(archivedTasks.every((Task item) => item.isArchived), isTrue);
      expect(
        events.where(
          (TaskHistoryEvent event) =>
              event.eventType == TaskHistoryEventType.archived,
        ),
        hasLength(1),
      );
      expect(
        events.where(
          (TaskHistoryEvent event) =>
              event.eventType == TaskHistoryEventType.completed,
        ),
        hasLength(1),
      );
    });

    test('missing and soft-deleted tasks cannot be archived', () async {
      await expectLater(
        repository.archive('missing'),
        throwsA(isA<StateError>()),
      );
      final Task task = await repository.create(
        const TaskDraft(title: 'Soft-deleted'),
      );
      await repository.delete(task.id);
      final List<TaskHistoryEvent> before = await repository.getHistoryForTask(
        task.id,
      );

      await expectLater(
        repository.archive(task.id),
        throwsA(isA<StateError>()),
      );

      final List<TaskHistoryEvent> after = await repository.getHistoryForTask(
        task.id,
      );
      expect(after.map((event) => event.id), before.map((event) => event.id));
      expect(
        after.map((event) => event.eventType),
        before.map((event) => event.eventType),
      );
    });

    test('completed tasks cannot be directly deleted', () async {
      final Task task = await repository.create(
        const TaskDraft(title: 'Completed'),
      );
      await repository.complete(task.id);
      final List<TaskHistoryEvent> before = await repository.getHistoryForTask(
        task.id,
      );

      await expectLater(repository.delete(task.id), throwsA(isA<StateError>()));

      final List<TaskHistoryEvent> after = await repository.getHistoryForTask(
        task.id,
      );
      expect(after.map((event) => event.id), before.map((event) => event.id));
      expect(
        after.map((event) => event.eventType),
        before.map((event) => event.eventType),
      );
      expect((await repository.getById(task.id))!.deletedAt, isNull);
    });
  });

  test(
    'rejected transitions for missing or deleted tasks add no history',
    () async {
      const String missingId = 'missing';
      await expectLater(
        repository.complete(missingId),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        repository.reopen(missingId),
        throwsA(isA<StateError>()),
      );
      expect(await repository.getAllHistory(), isEmpty);

      final task = await repository.create(TaskDraft(title: 'Deleted'));
      await repository.delete(task.id);
      final before = await repository.getHistoryForTask(task.id);

      await expectLater(
        repository.complete(task.id),
        throwsA(isA<StateError>()),
      );
      await expectLater(repository.reopen(task.id), throwsA(isA<StateError>()));

      final after = await repository.getHistoryForTask(task.id);
      expect(after.map((event) => event.id), before.map((event) => event.id));
      expect(
        after.map((event) => event.eventType),
        before.map((event) => event.eventType),
      );
    },
  );

  test('soft delete retains history', () async {
    final task = await repository.create(TaskDraft(title: 'Del'));
    await repository.delete(task.id);
    expect(await repository.getById(task.id), isNull);
    final history = await repository.getHistoryForTask(task.id);
    expect(
      history.map((e) => e.eventType),
      contains(TaskHistoryEventType.deleted),
    );
  });
}

typedef _HistoryPayload = ({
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

_HistoryPayload _historyPayload(TaskHistoryEvent event) => (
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
