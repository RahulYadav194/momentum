import 'dart:async';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/app/router.dart';
import 'package:momentum/app/routes.dart';
import 'package:momentum/core/database/app_database.dart' hide Goal, Task;
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/goals/data/drift_goal_repository.dart';
import 'package:momentum/features/goals/data/goal_providers.dart';
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/goals/presentation/goal_target_date_label.dart';
import 'package:momentum/features/goals/presentation/goal_task_workspace.dart';
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/data/task_providers.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/presentation/task_tile.dart';

import '../../helpers/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late DriftGoalRepository goalRepository;
  late DriftTaskRepository taskRepository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    goalRepository = DriftGoalRepository(database);
    taskRepository = DriftTaskRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    String initialLocation = AppRoutes.goals,
    List<dynamic> overrides = const <dynamic>[],
    bool settle = true,
  }) async {
    final preferences = await createTestPreferences(<String, Object>{});
    await tester.pumpWidget(
      buildTestApp(
        preferences: preferences,
        router: createRouter(initialLocation: initialLocation),
        overrides: <dynamic>[
          appDatabaseProvider.overrideWithValue(database),
          ...overrides,
        ],
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('filters Goals by lifecycle and validates Goal creation', (
    WidgetTester tester,
  ) async {
    final Goal activeGoal = await goalRepository.create(
      const GoalDraft(title: 'Active goal'),
    );
    final Goal completedGoal = await goalRepository.create(
      const GoalDraft(title: 'Completed goal'),
    );
    await goalRepository.complete(completedGoal.id);
    final Goal archivedGoal = await goalRepository.create(
      const GoalDraft(title: 'Archived goal'),
    );
    await goalRepository.archive(archivedGoal.id);

    await pumpApp(tester);

    expect(find.text(activeGoal.title), findsOneWidget);
    expect(find.text(completedGoal.title), findsNothing);
    expect(find.text(archivedGoal.title), findsNothing);

    await tester.tap(find.text('Completed').first);
    await tester.pumpAndSettle();
    expect(find.text(completedGoal.title), findsOneWidget);
    expect(find.text(activeGoal.title), findsNothing);

    await tester.tap(find.text('Archived').first);
    await tester.pumpAndSettle();
    expect(find.text(archivedGoal.title), findsOneWidget);
    expect(find.text(completedGoal.title), findsNothing);

    await tester.tap(find.text('Active').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Goal'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Create Goal'));
    await tester.pumpAndSettle();
    expect(find.text('Title is required'), findsOneWidget);

    await tester.tap(find.text('Add target date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Fresh goal');
    await tester.enterText(find.byType(TextFormField).last, 'A guiding note');
    await tester.tap(find.widgetWithText(FilledButton, 'Create Goal'));
    await tester.pumpAndSettle();
    expect(find.text('Fresh goal'), findsOneWidget);
    expect(find.text('A guiding note'), findsOneWidget);
    expect(
      (await goalRepository.getAll())
          .singleWhere((Goal goal) => goal.title == 'Fresh goal')
          .targetDate,
      isNotNull,
    );
    await tester.tap(find.text('Fresh goal'));
    await tester.pumpAndSettle();
    expect(find.text('A guiding note'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Fresh goal'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('Goal lifecycle confirmations preserve associated task states', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Finish a course'),
    );
    final Task pendingTask = await taskRepository.create(
      TaskDraft(title: 'Review notes', goalId: goal.id),
    );
    final Task completedTask = await taskRepository.create(
      TaskDraft(title: 'Watch lesson', goalId: goal.id),
    );
    await taskRepository.complete(completedTask.id);

    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));

    expect(find.text('Pending tasks'), findsOneWidget);
    expect(find.text('Completed tasks'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(2));
    expect(find.text(pendingTask.title), findsOneWidget);
    expect(find.text(completedTask.title), findsOneWidget);

    await tester.tap(find.text('Complete Goal'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '1 pending task will remain pending. Completing this Goal will not change its associated tasks.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Complete'));
    await tester.pumpAndSettle();

    expect(
      (await goalRepository.getById(goal.id))!.status,
      GoalStatus.completed,
    );
    expect(
      (await taskRepository.getById(pendingTask.id))!.status,
      TaskStatus.pending,
    );
    expect(
      (await taskRepository.getById(completedTask.id))!.status,
      TaskStatus.completed,
    );

    await tester.tap(find.text('Reopen'));
    await tester.pumpAndSettle();
    expect(find.text('Reopen Goal?'), findsOneWidget);
    await tester.tap(find.text('Reopen').last);
    await tester.pumpAndSettle();
    expect((await goalRepository.getById(goal.id))!.isActive, isTrue);

    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Archive Goal?'), findsOneWidget);
    await tester.tap(find.text('Archive').last);
    await tester.pumpAndSettle();
    expect((await goalRepository.getById(goal.id))!.isArchived, isTrue);
    expect(
      (await taskRepository.getById(pendingTask.id))!.status,
      TaskStatus.pending,
    );
    expect(
      (await taskRepository.getById(completedTask.id))!.status,
      TaskStatus.completed,
    );
    await disposeApp(tester);
  });

  testWidgets('Goal completion confirmation counts only eligible pending tasks', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Eligible confirmation count'),
    );
    final Task activePending = await taskRepository.create(
      TaskDraft(title: 'Active pending', goalId: goal.id),
    );
    final Task archivedPending = await taskRepository.create(
      TaskDraft(title: 'Archived pending', goalId: goal.id),
    );
    await (database.update(database.tasks)
          ..where((row) => row.id.equals(archivedPending.id)))
        .write(TasksCompanion(archivedAt: drift.Value(DateTime.now())));
    final Task deletedPending = await taskRepository.create(
      TaskDraft(title: 'Deleted pending', goalId: goal.id),
    );
    await taskRepository.delete(deletedPending.id);
    final Task completedTask = await taskRepository.create(
      TaskDraft(title: 'Completed task', goalId: goal.id),
    );
    await taskRepository.complete(completedTask.id);

    final List<Task> tasksBefore = await taskRepository.getTasksForGoal(
      goal.id,
    );
    final Map<String, TaskStatus> statusesBefore = <String, TaskStatus>{
      for (final Task task in tasksBefore) task.id: task.status,
    };
    final Map<String, List<String>> historyBefore = <String, List<String>>{
      for (final Task task in tasksBefore)
        task.id: (await taskRepository.getHistoryForTask(
          task.id,
        )).map((event) => '${event.id}:${event.eventType.name}').toList(),
    };

    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));
    await tester.tap(find.text('Complete Goal'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        '1 pending task will remain pending. Completing this Goal will not change its associated tasks.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Complete'));
    await tester.pumpAndSettle();

    final List<Task> tasksAfter = await taskRepository.getTasksForGoal(goal.id);
    expect(<String, TaskStatus>{
      for (final Task task in tasksAfter) task.id: task.status,
    }, statusesBefore);
    for (final Task task in tasksAfter) {
      expect(
        (await taskRepository.getHistoryForTask(
          task.id,
        )).map((event) => '${event.id}:${event.eventType.name}'),
        historyBefore[task.id],
      );
    }
    expect((await goalRepository.getById(goal.id))!.isCompleted, isTrue);
    expect(activePending.status, TaskStatus.pending);
    await disposeApp(tester);
  });

  testWidgets('creates a pending Task from an active Goal', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Build a portfolio'),
    );
    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));

    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);
    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byKey(const ValueKey<String>('task-goal-selector')),
          )
          .initialValue,
      goal.id,
    );

    await tester.enterText(
      find.byType(TextFormField).first,
      'Draft portfolio sections',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('task-form-save')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('task-form-save')));
    await tester.pumpAndSettle();

    final Task created = (await taskRepository.getAll()).single;
    expect(created.goalId, goal.id);
    expect(created.status, TaskStatus.pending);
    final history = await taskRepository.getHistoryForTask(created.id);
    expect(history, hasLength(1));
    expect(history.single.eventType, TaskHistoryEventType.created);
    expect(history.single.newGoalId, goal.id);
    await disposeApp(tester);
  });

  testWidgets('edits Goal details and clears the optional target date', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      GoalDraft(
        title: 'Original Goal',
        description: 'Original description',
        targetDate: DateTime(2027, 1, 15),
      ),
    );

    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));

    expect(find.byType(GoalTargetDateLabel), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Updated Goal');
    await tester.enterText(find.byType(TextFormField).last, '');
    await tester.tap(find.byTooltip('Clear target date'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();

    final Goal updated = (await goalRepository.getById(goal.id))!;
    expect(updated.title, 'Updated Goal');
    expect(updated.description, isNull);
    expect(updated.targetDate, isNull);
    expect(find.text('No target date'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets(
    'archived Goal details retain tasks read-only and can be restored',
    (WidgetTester tester) async {
      final Goal goal = await goalRepository.create(
        const GoalDraft(title: 'Reference goal'),
      );
      final Task archivedTask = await taskRepository.create(
        TaskDraft(title: 'Archived task', goalId: goal.id),
      );
      await taskRepository.complete(archivedTask.id);
      await taskRepository.archive(archivedTask.id);
      final Task deletedTask = await taskRepository.create(
        TaskDraft(title: 'Deleted task', goalId: goal.id),
      );
      await taskRepository.delete(deletedTask.id);
      await goalRepository.archive(goal.id);

      await pumpApp(
        tester,
        initialLocation: AppRoutes.goalDetailsPath(goal.id),
      );

      expect(
        find.text(
          'Archived Goals and their associated tasks are shown read-only.',
        ),
        findsOneWidget,
      );
      expect(find.text(archivedTask.title), findsOneWidget);
      expect(find.text(deletedTask.title), findsOneWidget);
      expect(find.text('Deleted'), findsOneWidget);
      expect(find.text('Archived'), findsWidgets);
      expect(find.text('Edit'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);

      await tester.tap(find.text('Restore').first);
      await tester.pumpAndSettle();
      expect(find.text('Restore Goal?'), findsOneWidget);
      await tester.tap(find.text('Restore').last);
      await tester.pumpAndSettle();

      expect((await goalRepository.getById(goal.id))!.isArchived, isFalse);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text(archivedTask.title), findsOneWidget);
      expect(find.text(deletedTask.title), findsOneWidget);
      await disposeApp(tester);
    },
  );

  testWidgets('Goals screen shows loading and error recovery states', (
    WidgetTester tester,
  ) async {
    final StreamController<List<Goal>> controller =
        StreamController<List<Goal>>();
    addTearDown(controller.close);

    await pumpApp(
      tester,
      overrides: <dynamic>[
        goalListProvider.overrideWith((Ref ref) => controller.stream),
      ],
      settle: false,
    );
    expect(find.text('Loading goals'), findsOneWidget);

    controller.add(<Goal>[]);
    await tester.pumpAndSettle();
    expect(find.text('No active goals'), findsOneWidget);

    await disposeApp(tester);
    await pumpApp(
      tester,
      overrides: <dynamic>[
        goalListProvider.overrideWith(
          (Ref ref) => Stream<List<Goal>>.error(StateError('database error')),
        ),
      ],
    );

    expect(
      find.text('Could not load goals. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Retry goals'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('Goal cards show eligible task progress', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Card progress'),
    );
    await taskRepository.create(
      TaskDraft(title: 'Pending task', goalId: goal.id),
    );
    final Task completed = await taskRepository.create(
      TaskDraft(title: 'Completed task', goalId: goal.id),
    );
    await taskRepository.complete(completed.id);
    final Task archived = await taskRepository.create(
      TaskDraft(title: 'Archived task', goalId: goal.id),
    );
    await taskRepository.complete(archived.id);
    await taskRepository.archive(archived.id);

    await pumpApp(tester);

    expect(find.text('1 of 2 tasks completed'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Archived task'), findsNothing);
    await disposeApp(tester);
  });

  testWidgets('Goal card progress error can be retried accessibly', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Retry progress'),
    );
    await taskRepository.create(
      TaskDraft(title: 'Retry progress task', goalId: goal.id),
    );
    final List<Task> activeTasks = await taskRepository.getAll();
    int attempts = 0;

    await pumpApp(
      tester,
      overrides: <dynamic>[
        taskListProvider.overrideWith((Ref ref) {
          attempts++;
          if (attempts == 1) {
            return Stream<List<Task>>.error(StateError('temporary failure'));
          }
          return Stream<List<Task>>.value(activeTasks);
        }),
      ],
    );

    expect(find.text('Task progress unavailable'), findsOneWidget);
    final Finder retry = find.byKey(
      ValueKey<String>('goal-progress-retry-${goal.id}'),
    );
    expect(retry, findsOneWidget);
    final SemanticsData semantics = tester
        .getSemantics(retry)
        .getSemanticsData();
    expect(semantics.label, 'Retry task progress for Retry progress');
    expect(semantics.hasAction(SemanticsAction.tap), isTrue);

    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('0 of 1 tasks completed'), findsOneWidget);
    expect(find.text('Task progress unavailable'), findsNothing);
    expect(attempts, greaterThan(1));
    await disposeApp(tester);
  });

  testWidgets('Goal details separate eligible and retained tasks', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Detail progress'),
    );
    await taskRepository.create(
      TaskDraft(title: 'Eligible pending', goalId: goal.id),
    );
    final Task completed = await taskRepository.create(
      TaskDraft(title: 'Eligible completed', goalId: goal.id),
    );
    await taskRepository.complete(completed.id);
    final Task archived = await taskRepository.create(
      TaskDraft(title: 'Retained archived', goalId: goal.id),
    );
    await taskRepository.complete(archived.id);
    await taskRepository.archive(archived.id);
    final Task deleted = await taskRepository.create(
      TaskDraft(title: 'Retained deleted', goalId: goal.id),
    );
    await taskRepository.delete(deleted.id);

    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));

    expect(find.text('1 of 2 eligible tasks completed'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(2));
    expect(
      find.text('Retained tasks (not included in progress)'),
      findsOneWidget,
    );
    expect(find.text('Eligible pending'), findsOneWidget);
    expect(find.text('Eligible completed'), findsOneWidget);
    expect(find.text('Retained archived'), findsOneWidget);
    expect(find.text('Retained deleted'), findsOneWidget);
    expect(find.text('Unplanned 1'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('Goal detail progress reacts to task completion and reopening', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Reactive progress'),
    );
    final Task task = await taskRepository.create(
      TaskDraft(title: 'Changeable task', goalId: goal.id),
    );

    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));
    expect(find.text('0 of 1 eligible tasks completed'), findsOneWidget);

    await taskRepository.complete(task.id);
    await tester.pumpAndSettle();
    expect(find.text('1 of 1 eligible tasks completed'), findsOneWidget);

    await taskRepository.reopen(task.id);
    await tester.pumpAndSettle();
    expect(find.text('0 of 1 eligible tasks completed'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('zero-task Goals have no misleading progress indicator', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'No task progress'),
    );

    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));

    expect(find.text('No eligible tasks yet.'), findsOneWidget);
    expect(find.text('No eligible tasks'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await disposeApp(tester);
  });

  testWidgets('target date timing appears on cards and Goal details', (
    WidgetTester tester,
  ) async {
    final DateTime today = DateTime.now();
    final Goal upcoming = await goalRepository.create(
      GoalDraft(
        title: 'Upcoming target',
        targetDate: DateTime(today.year, today.month, today.day + 2),
      ),
    );
    await goalRepository.create(
      GoalDraft(
        title: 'Passed target',
        targetDate: DateTime(today.year, today.month, today.day - 2),
      ),
    );

    await pumpApp(tester);
    expect(find.textContaining('Upcoming target - '), findsOneWidget);
    expect(find.textContaining('Target date passed - '), findsOneWidget);

    await tester.tap(find.text(upcoming.title));
    await tester.pumpAndSettle();
    expect(find.textContaining('Upcoming target - '), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('target date on the fixed local day is labeled today', (
    WidgetTester tester,
  ) async {
    final DateTime fixedDate = DateTime(2026, 11, 30);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoalTargetDateLabel(
            targetDate: fixedDate,
            currentDate: DateTime(2026, 11, 30, 23, 59),
          ),
        ),
      ),
    );

    expect(find.textContaining('Target date is today - '), findsOneWidget);
  });

  testWidgets(
    'Goal target date label distinguishes upcoming and passed dates',
    (WidgetTester tester) async {
      final DateTime currentDate = DateTime(2026, 12, 3);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                GoalTargetDateLabel(
                  targetDate: DateTime(2026, 12, 4),
                  currentDate: currentDate,
                ),
                GoalTargetDateLabel(
                  targetDate: DateTime(2026, 12, 2),
                  currentDate: currentDate,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.textContaining('Upcoming target - '), findsOneWidget);
      expect(find.textContaining('Target date passed - '), findsOneWidget);
    },
  );

  testWidgets('Goal target date label refreshes at local midnight', (
    WidgetTester tester,
  ) async {
    DateTime now = DateTime(2026, 12, 3, 23, 59);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoalTargetDateLabel(
            targetDate: DateTime(2026, 12, 4),
            clock: () => now,
          ),
        ),
      ),
    );
    expect(find.textContaining('Upcoming target - '), findsOneWidget);

    now = DateTime(2026, 12, 4);
    await tester.pump(const Duration(minutes: 1));
    expect(find.textContaining('Target date is today - '), findsOneWidget);

    now = DateTime(2026, 12, 5);
    await tester.pump(const Duration(days: 1));
    expect(find.textContaining('Target date passed - '), findsOneWidget);
  });

  testWidgets('Goal target date label refreshes when app resumes', (
    WidgetTester tester,
  ) async {
    DateTime now = DateTime(2026, 12, 3, 23, 59);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoalTargetDateLabel(
            targetDate: DateTime(2026, 12, 4),
            clock: () => now,
          ),
        ),
      ),
    );
    expect(find.textContaining('Upcoming target - '), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = DateTime(2026, 12, 4, 0, 5);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.textContaining('Target date is today - '), findsOneWidget);
  });

  testWidgets('Goal activity uses existing lifecycle and task history', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Activity Goal'),
    );
    final Task task = await taskRepository.create(
      TaskDraft(title: 'Original task title', goalId: goal.id),
    );
    await taskRepository.update(
      task.id,
      const TaskUpdate(title: 'Current task title'),
    );
    await taskRepository.complete(task.id);

    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));
    await tester.scrollUntilVisible(
      find.text(
        'Events sharing a recorded time are shown in a stable order; '
        'their actual sequence is unavailable.',
      ),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Events sharing a recorded time are shown in a stable order; '
        'their actual sequence is unavailable.',
      ),
      findsOneWidget,
    );
    expect(find.text('Goal created'), findsOneWidget);
    expect(find.text('Current task title - Task completed'), findsOneWidget);
    expect(find.text('Original task title - Task completed'), findsNothing);
    await disposeApp(tester);
  });

  testWidgets('archived Goal list cards do not show active progress', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Archived progress'),
    );
    await taskRepository.create(
      TaskDraft(title: 'Still pending', goalId: goal.id),
    );
    await goalRepository.archive(goal.id);

    await pumpApp(tester);
    await tester.tap(find.text('Archived').first);
    await tester.pumpAndSettle();

    expect(
      find.text('Progress is not shown for archived Goals.'),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.tap(find.text(goal.title));
    await tester.pumpAndSettle();
    expect(find.text('0 of 1 eligible tasks completed'), findsOneWidget);
    expect(
      find.text('Progress is not shown for archived Goals.'),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await disposeApp(tester);
  });

  testWidgets(
    'Goal workspace filters planning categories and reacts to task changes',
    (WidgetTester tester) async {
      final Goal goal = await goalRepository.create(
        const GoalDraft(title: 'Workspace filters'),
      );
      final DateTime now = DateTime.now();
      final DateTime today = DateTime(now.year, now.month, now.day);
      final Task unplanned = await taskRepository.create(
        TaskDraft(title: 'Unplanned task', goalId: goal.id),
      );
      final Task todayTask = await taskRepository.create(
        TaskDraft(title: 'Today task', goalId: goal.id, plannedDate: today),
      );
      await taskRepository.create(
        TaskDraft(
          title: 'Upcoming task',
          goalId: goal.id,
          plannedDate: DateTime(today.year, today.month, today.day + 2),
        ),
      );
      await taskRepository.create(
        TaskDraft(
          title: 'Overdue plan task',
          goalId: goal.id,
          plannedDate: DateTime(today.year, today.month, today.day - 2),
        ),
      );
      final Task completedTask = await taskRepository.create(
        TaskDraft(title: 'Completed task', goalId: goal.id),
      );
      await taskRepository.complete(completedTask.id);

      await pumpApp(
        tester,
        initialLocation: AppRoutes.goalDetailsPath(goal.id),
      );

      expect(find.text('Unplanned 1'), findsOneWidget);
      expect(find.text('Today 1'), findsOneWidget);
      expect(find.text('Upcoming 1'), findsOneWidget);
      expect(find.text('Overdue plan 1'), findsOneWidget);

      final Finder todayFilter = find.byKey(
        const ValueKey<String>('goal-planning-filter-today'),
      );
      await _reveal(tester, todayFilter);
      await tester.tap(todayFilter);
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey<String>('task-actions-${todayTask.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey<String>('task-actions-${completedTask.id}')),
        findsNothing,
      );
      expect(tester.widget<FilterChip>(todayFilter).selected, isTrue);

      await _reveal(tester, todayFilter);
      await tester.tap(todayFilter);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(todayFilter).selected, isFalse);
      expect(
        find.byKey(ValueKey<String>('task-actions-${unplanned.id}')),
        findsOneWidget,
      );

      final Finder statusFilter = find.byKey(
        const ValueKey<String>('goal-task-status-filter'),
      );
      await _reveal(tester, statusFilter);
      await tester.tap(
        find.descendant(of: statusFilter, matching: find.text('Completed')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey<String>('task-actions-${completedTask.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey<String>('task-actions-${unplanned.id}')),
        findsNothing,
      );

      await _reveal(tester, statusFilter);
      await tester.tap(
        find.descendant(of: statusFilter, matching: find.text('All')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey<String>('task-actions-${completedTask.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey<String>('task-actions-${unplanned.id}')),
        findsOneWidget,
      );

      await taskRepository.update(
        unplanned.id,
        TaskUpdate(
          plannedDate: DateTime(today.year, today.month, today.day + 1),
        ),
      );
      final List<Task> updatedGoalTasks = await taskRepository.getTasksForGoal(
        goal.id,
      );
      expect(
        updatedGoalTasks
            .singleWhere((Task task) => task.id == unplanned.id)
            .plannedDate,
        DateTime(today.year, today.month, today.day + 1),
      );
      await _reveal(
        tester,
        find.byKey(const ValueKey<String>('goal-planning-filter-unplanned')),
      );
      await _waitForChipLabel(
        tester,
        key: 'goal-planning-filter-unplanned',
        label: 'Unplanned 0',
      );
      await _waitForChipLabel(
        tester,
        key: 'goal-planning-filter-upcoming',
        label: 'Upcoming 2',
      );

      await _reveal(tester, todayFilter);
      await tester.tap(todayFilter);
      await tester.pumpAndSettle();
      final Finder todayCheckbox = find.byWidgetPredicate(
        (Widget widget) =>
            widget is Checkbox &&
            widget.semanticLabel == 'Mark Today task as complete',
      );
      await _reveal(tester, todayCheckbox);
      await tester.tap(todayCheckbox);
      await tester.pumpAndSettle();
      expect(find.text('Today 0'), findsOneWidget);
      expect((await taskRepository.getById(todayTask.id))!.isCompleted, isTrue);

      await _reveal(tester, statusFilter);
      await tester.tap(
        find.descendant(of: statusFilter, matching: find.text('Completed')),
      );
      await tester.pumpAndSettle();
      final Finder reopen = find.byTooltip('Reopen Today task');
      await _reveal(tester, reopen);
      await tester.tap(reopen);
      await tester.pumpAndSettle();
      final Task reopenedTask = (await taskRepository.getById(todayTask.id))!;
      expect(reopenedTask.status, TaskStatus.pending);
      expect(reopenedTask.completedAt, isNotNull);

      await disposeApp(tester);
    },
  );

  testWidgets('Goal workspace sorts category tasks by selected date', (
    WidgetTester tester,
  ) async {
    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Workspace sorting'),
    );
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final Task laterPlan = await taskRepository.create(
      TaskDraft(
        title: 'Later plan',
        goalId: goal.id,
        plannedDate: DateTime(today.year, today.month, today.day + 3),
        dueDate: DateTime(today.year, today.month, today.day + 1),
      ),
    );
    final Task earlierPlan = await taskRepository.create(
      TaskDraft(
        title: 'Earlier plan',
        goalId: goal.id,
        plannedDate: DateTime(today.year, today.month, today.day + 1),
        dueDate: DateTime(today.year, today.month, today.day + 3),
      ),
    );

    await pumpApp(tester, initialLocation: AppRoutes.goalDetailsPath(goal.id));
    final Finder upcomingFilter = find.byKey(
      const ValueKey<String>('goal-planning-filter-upcoming'),
    );
    await _reveal(tester, upcomingFilter);
    await tester.tap(upcomingFilter);
    await tester.pumpAndSettle();

    final Finder sort = find.byKey(const ValueKey<String>('goal-task-sort'));
    await _reveal(tester, sort);
    await tester.tap(sort);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan Date ascending').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .getTopLeft(
            find.byKey(ValueKey<String>('task-actions-${earlierPlan.id}')),
          )
          .dy,
      lessThan(
        tester
            .getTopLeft(
              find.byKey(ValueKey<String>('task-actions-${laterPlan.id}')),
            )
            .dy,
      ),
    );

    await _reveal(tester, sort);
    await tester.tap(sort);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Due Date ascending').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .getTopLeft(
            find.byKey(ValueKey<String>('task-actions-${laterPlan.id}')),
          )
          .dy,
      lessThan(
        tester
            .getTopLeft(
              find.byKey(ValueKey<String>('task-actions-${earlierPlan.id}')),
            )
            .dy,
      ),
    );
    await disposeApp(tester);
  });

  testWidgets(
    'Completed Goal tasks stay actionable but Archived Goal tasks do not',
    (WidgetTester tester) async {
      final Goal completedGoal = await goalRepository.create(
        const GoalDraft(title: 'Completed workspace Goal'),
      );
      final Task completedGoalTask = await taskRepository.create(
        TaskDraft(title: 'Completed Goal task', goalId: completedGoal.id),
      );
      await goalRepository.complete(completedGoal.id);

      await pumpApp(
        tester,
        initialLocation: AppRoutes.goalDetailsPath(completedGoal.id),
      );
      expect(find.text('Create task'), findsNothing);
      expect(
        find.byKey(ValueKey<String>('task-actions-${completedGoalTask.id}')),
        findsOneWidget,
      );
      final Finder completedGoalCheckbox = find.byWidgetPredicate(
        (Widget widget) =>
            widget is Checkbox &&
            widget.semanticLabel == 'Mark Completed Goal task as complete',
      );
      await _reveal(tester, completedGoalCheckbox);
      await tester.tap(completedGoalCheckbox);
      await tester.pumpAndSettle();
      expect(
        (await taskRepository.getById(completedGoalTask.id))!.isCompleted,
        isTrue,
      );
      final Finder reopenCompletedGoalTask = find.byTooltip(
        'Reopen Completed Goal task',
      );
      await _reveal(tester, reopenCompletedGoalTask);
      await tester.tap(reopenCompletedGoalTask);
      await tester.pumpAndSettle();
      final Task reopenedCompletedGoalTask = (await taskRepository.getById(
        completedGoalTask.id,
      ))!;
      expect(reopenedCompletedGoalTask.status, TaskStatus.pending);
      expect(reopenedCompletedGoalTask.completedAt, isNotNull);

      final Goal archivedGoal = await goalRepository.create(
        const GoalDraft(title: 'Archived workspace Goal'),
      );
      final Task archivedGoalTask = await taskRepository.create(
        TaskDraft(title: 'Archived Goal task', goalId: archivedGoal.id),
      );
      await goalRepository.archive(archivedGoal.id);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await pumpApp(
        tester,
        initialLocation: AppRoutes.goalDetailsPath(archivedGoal.id),
      );

      expect(find.text('Create task'), findsNothing);
      expect(
        find.byKey(ValueKey<String>('task-actions-${archivedGoalTask.id}')),
        findsNothing,
      );
      expect(find.byType(TaskTile), findsNothing);
      expect(find.byType(GoalTaskReadOnlyTile), findsOneWidget);
      expect(find.byTooltip('Reopen Archived Goal task'), findsNothing);
      await _reveal(tester, find.text('Archived Goal task'));
      await tester.tap(find.text('Archived Goal task'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNothing);
      expect(
        (await taskRepository.getById(archivedGoalTask.id))!.status,
        TaskStatus.pending,
      );
      await disposeApp(tester);
    },
  );
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

Future<void> _waitForChipLabel(
  WidgetTester tester, {
  required String key,
  required String label,
}) async {
  final Finder chipFinder = find.byKey(ValueKey<String>(key));
  for (int attempt = 0; attempt < 40; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pumpAndSettle();
    if (chipFinder.evaluate().isEmpty) continue;
    final Widget chipLabel = tester.widget<FilterChip>(chipFinder).label;
    if (chipLabel is Text && chipLabel.data == label) return;
  }
  fail('Expected planning chip "$label" to be displayed.');
}
