import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart' as db;
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/goals/data/drift_goal_repository.dart';
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late db.AppDatabase database;
  late DriftGoalRepository goalRepository;
  late DriftTaskRepository taskRepository;

  setUp(() {
    database = db.AppDatabase(NativeDatabase.memory());
    goalRepository = DriftGoalRepository(database);
    taskRepository = DriftTaskRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'tasks may be unassigned and record initial Goal on Created event',
    () async {
      final Goal goal = await goalRepository.create(
        const GoalDraft(title: 'Get healthier'),
      );
      final Task unassigned = await taskRepository.create(
        const TaskDraft(title: 'Unassigned task'),
      );
      final Task assigned = await taskRepository.create(
        TaskDraft(title: 'Take a walk', goalId: goal.id),
      );

      expect(unassigned.goalId, isNull);
      expect(assigned.goalId, goal.id);
      final List<TaskHistoryEvent> history = await taskRepository
          .getHistoryForTask(assigned.id);
      expect(history, hasLength(1));
      expect(history.single.eventType, TaskHistoryEventType.created);
      expect(history.single.previousGoalId, isNull);
      expect(history.single.newGoalId, goal.id);
    },
  );

  test(
    'assignment, reassignment, removal, and no-op updates are recorded once',
    () async {
      final Goal firstGoal = await goalRepository.create(
        const GoalDraft(title: 'First goal'),
      );
      final Goal secondGoal = await goalRepository.create(
        const GoalDraft(title: 'Second goal'),
      );
      final Task task = await taskRepository.create(
        TaskDraft(title: 'Task', goalId: firstGoal.id),
      );

      await taskRepository.update(task.id, TaskUpdate(goalId: secondGoal.id));
      await taskRepository.update(task.id, TaskUpdate(goalId: secondGoal.id));
      await taskRepository.update(task.id, const TaskUpdate(clearGoalId: true));

      final List<TaskHistoryEvent> history = await taskRepository
          .getHistoryForTask(task.id);
      expect(
        history.map((TaskHistoryEvent event) => event.eventType),
        <TaskHistoryEventType>[
          TaskHistoryEventType.created,
          TaskHistoryEventType.goalChanged,
          TaskHistoryEventType.goalChanged,
        ],
      );
      expect(history[1].previousGoalId, firstGoal.id);
      expect(history[1].newGoalId, secondGoal.id);
      expect(history[2].previousGoalId, secondGoal.id);
      expect(history[2].newGoalId, isNull);
      final Task updated = (await taskRepository.getById(task.id))!;
      expect(updated.goalId, isNull);
      expect(updated.status, TaskStatus.pending);
    },
  );

  test('completed and reopened tasks cannot change Goal assignment', () async {
    final Goal firstGoal = await goalRepository.create(
      const GoalDraft(title: 'First goal'),
    );
    final Goal secondGoal = await goalRepository.create(
      const GoalDraft(title: 'Second goal'),
    );
    final Task task = await taskRepository.create(
      TaskDraft(title: 'Locked task', goalId: firstGoal.id),
    );

    await taskRepository.complete(task.id);
    await expectLater(
      taskRepository.update(task.id, TaskUpdate(goalId: secondGoal.id)),
      throwsA(isA<StateError>()),
    );

    await taskRepository.reopen(task.id);
    await taskRepository.complete(task.id);
    await taskRepository.reopen(task.id);
    await expectLater(
      taskRepository.update(task.id, const TaskUpdate(clearGoalId: true)),
      throwsA(isA<StateError>()),
    );

    final Task persisted = (await taskRepository.getById(task.id))!;
    expect(persisted.goalId, firstGoal.id);
    expect(persisted.areDetailsLocked, isTrue);
    expect(
      (await taskRepository.getHistoryForTask(task.id)).where(
        (TaskHistoryEvent event) =>
            event.eventType == TaskHistoryEventType.goalChanged,
      ),
      isEmpty,
    );
  });

  test('only active Goals accept new task assignments or changes', () async {
    final Goal active = await goalRepository.create(
      const GoalDraft(title: 'Active goal'),
    );
    final Goal completed = await goalRepository.create(
      const GoalDraft(title: 'Completed goal'),
    );
    await goalRepository.complete(completed.id);
    final Goal archived = await goalRepository.create(
      const GoalDraft(title: 'Archived goal'),
    );
    await goalRepository.archive(archived.id);

    await expectLater(
      taskRepository.create(
        TaskDraft(title: 'Completed goal task', goalId: completed.id),
      ),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      taskRepository.create(
        TaskDraft(title: 'Archived goal task', goalId: archived.id),
      ),
      throwsA(isA<StateError>()),
    );

    final Task task = await taskRepository.create(
      TaskDraft(title: 'Reassign task', goalId: active.id),
    );
    await expectLater(
      taskRepository.update(task.id, TaskUpdate(goalId: completed.id)),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      taskRepository.update(task.id, TaskUpdate(goalId: archived.id)),
      throwsA(isA<StateError>()),
    );
    expect((await taskRepository.getById(task.id))!.goalId, active.id);
    expect(
      (await taskRepository.getHistoryForTask(task.id)).where(
        (TaskHistoryEvent event) =>
            event.eventType == TaskHistoryEventType.goalChanged,
      ),
      isEmpty,
    );
  });

  test(
    'Goal-scoped queries include retained tasks without changing active queries',
    () async {
      final Goal goal = await goalRepository.create(
        const GoalDraft(title: 'Long-term goal'),
      );
      final Task active = await taskRepository.create(
        TaskDraft(title: 'Active task', goalId: goal.id),
      );
      final Task archived = await taskRepository.create(
        TaskDraft(title: 'Archived task', goalId: goal.id),
      );
      await taskRepository.complete(archived.id);
      await taskRepository.archive(archived.id);
      final Task deleted = await taskRepository.create(
        TaskDraft(title: 'Deleted task', goalId: goal.id),
      );
      await taskRepository.delete(deleted.id);

      final List<Task> goalTasks = await taskRepository.getTasksForGoal(
        goal.id,
      );
      expect(goalTasks.map((Task task) => task.id).toSet(), <String>{
        active.id,
        archived.id,
        deleted.id,
      });
      expect(
        goalTasks.singleWhere((Task task) => task.id == archived.id).isArchived,
        isTrue,
      );
      expect(
        goalTasks.singleWhere((Task task) => task.id == deleted.id).deletedAt,
        isNotNull,
      );

      expect(
        (await taskRepository.getAll()).map((Task task) => task.id),
        <String>[active.id],
      );
      expect(
        (await taskRepository.watchAll().first).map((Task task) => task.id),
        <String>[active.id],
      );
    },
  );
}
