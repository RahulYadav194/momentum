import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/goals/data/goal_providers.dart';
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/tasks/data/task_providers.dart';
import 'package:momentum/features/tasks/domain/task.dart';

import '../../helpers/fake_task_repository.dart';
import '../../helpers/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeTaskRepository repository;

  setUp(() {
    repository = FakeTaskRepository();
  });

  tearDown(() {
    repository.dispose();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Stream<List<Task>> Function()? taskStream,
    List<Goal> goals = const <Goal>[],
    bool settle = true,
  }) async {
    final preferences = await createTestPreferences(<String, Object>{});
    await tester.pumpWidget(
      buildTestApp(
        preferences: preferences,
        overrides: <dynamic>[
          taskRepositoryProvider.overrideWithValue(repository),
          taskListProvider.overrideWith(
            (Ref ref) => taskStream?.call() ?? repository.watchAll(),
          ),
          goalListProvider.overrideWith((Ref ref) => Stream.value(goals)),
        ],
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    // Navigate to the Tasks tab.
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Tasks'),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('shows empty state when there are no tasks', (tester) async {
    await pumpApp(tester);

    expect(find.text('No active tasks'), findsOneWidget);
  });

  testWidgets('shows loading state without hiding task creation', (
    tester,
  ) async {
    final StreamController<List<Task>> controller =
        StreamController<List<Task>>();
    addTearDown(controller.close);

    await pumpApp(tester, taskStream: () => controller.stream, settle: false);

    expect(find.text('Loading tasks'), findsOneWidget);
    expect(find.byTooltip('Add task'), findsOneWidget);
    expect(find.byTooltip('New task with details'), findsOneWidget);

    controller.add(<Task>[]);
    await tester.pumpAndSettle();
    expect(find.text('No active tasks'), findsOneWidget);
  });

  testWidgets('archived and deleted tasks are absent from active empty state', (
    tester,
  ) async {
    final Task archived = await repository.create(
      const TaskDraft(title: 'Archived task'),
    );
    await repository.complete(archived.id);
    await repository.archive(archived.id);
    final Task deleted = await repository.create(
      const TaskDraft(title: 'Deleted task'),
    );
    await repository.delete(deleted.id);

    await pumpApp(tester);

    expect(find.text('No active tasks'), findsOneWidget);
    expect(find.text('Archived task'), findsNothing);
    expect(find.text('Deleted task'), findsNothing);
  });

  testWidgets('shows tasks from the repository', (tester) async {
    await repository.create(const TaskDraft(title: 'First task'));
    await repository.create(const TaskDraft(title: 'Second task'));

    await pumpApp(tester);

    expect(find.text('First task'), findsOneWidget);
    expect(find.text('Second task'), findsOneWidget);
  });

  testWidgets('task priority is available through semantic labels', (
    tester,
  ) async {
    await repository.create(
      const TaskDraft(title: 'Low task', priority: TaskPriority.low),
    );
    await repository.create(
      const TaskDraft(title: 'Medium task', priority: TaskPriority.medium),
    );
    await repository.create(
      const TaskDraft(title: 'High task', priority: TaskPriority.high),
    );
    final SemanticsHandle semantics = tester.ensureSemantics();

    await pumpApp(tester);

    expect(find.text('Low'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    for (final (String id, String label) in <(String, String)>[
      ('fake-0', 'Low priority'),
      ('fake-1', 'Medium priority'),
      ('fake-2', 'High priority'),
    ]) {
      expect(
        tester
            .getSemantics(find.byKey(ValueKey<String>('task-priority-$id')))
            .getSemanticsData()
            .label,
        contains(label),
      );
    }

    semantics.dispose();
  });

  testWidgets('task completion and delete actions are named accessibly', (
    tester,
  ) async {
    final Task task = await repository.create(
      const TaskDraft(title: 'Accessible task'),
    );
    final SemanticsHandle semantics = tester.ensureSemantics();

    await pumpApp(tester);

    final SemanticsData checkbox = tester
        .getSemantics(find.byType(Checkbox).first)
        .getSemanticsData();
    expect(checkbox.label, 'Mark Accessible task as complete');
    expect(checkbox.hasAction(SemanticsAction.tap), isTrue);

    final SemanticsNode deleteNode = tester.getSemantics(
      find.byKey(ValueKey<String>('task-actions-${task.id}')),
    );
    final int deleteActionId = CustomSemanticsAction.getIdentifier(
      CustomSemanticsAction(label: 'Delete Accessible task'),
    );
    expect(
      deleteNode.getSemanticsData().customSemanticsActionIds,
      contains(deleteActionId),
    );

    final Dismissible dismissible = tester.widget(
      find.byType(Dismissible).first,
    );
    await dismissible.confirmDismiss!(DismissDirection.endToStart);
    await tester.pumpAndSettle();

    expect(find.text('Delete task?'), findsOneWidget);
    expect((await repository.getById(task.id))!.deletedAt, isNull);

    semantics.dispose();
  });

  testWidgets('completed tasks can be archived with confirmation', (
    tester,
  ) async {
    final Task task = await repository.create(
      const TaskDraft(title: 'Completed task to archive'),
    );
    await repository.complete(task.id);
    final SemanticsHandle semantics = tester.ensureSemantics();

    await pumpApp(tester);

    final SemanticsNode actionsNode = tester.getSemantics(
      find.byKey(ValueKey<String>('task-actions-${task.id}')),
    );
    final List<int> actionIds =
        actionsNode.getSemanticsData().customSemanticsActionIds ??
        const <int>[];
    expect(
      actionIds,
      contains(
        CustomSemanticsAction.getIdentifier(
          CustomSemanticsAction(label: 'Archive Completed task to archive'),
        ),
      ),
    );
    expect(
      actionIds,
      isNot(
        contains(
          CustomSemanticsAction.getIdentifier(
            CustomSemanticsAction(label: 'Delete Completed task to archive'),
          ),
        ),
      ),
    );

    final Dismissible dismissible = tester.widget(
      find.byType(Dismissible).first,
    );
    await dismissible.confirmDismiss!(DismissDirection.endToStart);
    await tester.pumpAndSettle();

    expect(find.text('Archive task?'), findsOneWidget);
    expect(
      find.textContaining('removed from active task views and retained'),
      findsOneWidget,
    );
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();

    expect(find.text('Completed task to archive'), findsNothing);
    expect((await repository.getById(task.id))!.isArchived, isTrue);
    expect(
      (await repository.getHistoryForTask(
        task.id,
      )).where((event) => event.eventType.name == 'archived'),
      hasLength(1),
    );
    semantics.dispose();
  });

  testWidgets('task metadata lays out on a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await repository.create(
      TaskDraft(
        title: 'A task title that wraps on a narrow display',
        description:
            'Long task details should wrap cleanly without obscuring task '
            'controls or its due date.',
        plannedDate: DateTime(2026, 11, 10),
        dueDate: DateTime(2026, 11, 12),
        priority: TaskPriority.high,
      ),
    );

    await pumpApp(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.text('A task title that wraps on a narrow display'),
      findsOneWidget,
    );
    expect(find.textContaining('Planned '), findsOneWidget);
    expect(find.textContaining('Due '), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
  });

  testWidgets('retry reloads tasks after a stream failure', (tester) async {
    int loadCount = 0;
    await pumpApp(
      tester,
      taskStream: () {
        loadCount++;
        return loadCount == 1
            ? Stream<List<Task>>.error(StateError('temporary failure'))
            : Stream<List<Task>>.value(<Task>[]);
      },
    );

    expect(
      find.text('Could not load tasks. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('temporary failure'), findsNothing);
    expect(find.text('Retry tasks'), findsOneWidget);

    await tester.tap(find.text('Retry tasks'));
    await tester.pumpAndSettle();

    expect(loadCount, 2);
    expect(find.text('No active tasks'), findsOneWidget);
    expect(find.text('Could not load tasks. Please try again.'), findsNothing);
  });

  testWidgets('quick-add creates a task', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), 'Quick task');
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('Quick task'), findsOneWidget);
    expect(find.text('No active tasks'), findsNothing);
  });

  testWidgets('successful quick-add dismisses keyboard without refocusing', (
    tester,
  ) async {
    await pumpApp(tester);
    final Finder input = find.byType(TextField);

    await tester.showKeyboard(input);
    await tester.enterText(input, 'Quick task without keyboard');
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('Quick task without keyboard'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(tester.widget<TextField>(input).focusNode!.hasFocus, isFalse);
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);

    await tester.pump();
    expect(tester.widget<TextField>(input).focusNode!.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.showKeyboard(input);
    expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('failed quick-add keeps the task input and error feedback', (
    tester,
  ) async {
    repository = _FailingTaskRepository();
    await pumpApp(tester);
    final Finder input = find.byType(TextField);

    await tester.showKeyboard(input);
    await tester.enterText(input, 'Retry this task');
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Create failed'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller!.text, 'Retry this task');
    expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets(
    'successful detailed task creation closes and dismisses keyboard',
    (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byTooltip('New task with details'));
      await tester.pumpAndSettle();
      final Finder titleInput = find.byType(TextFormField).first;
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(titleInput, 'Detailed keyboard test');
      await tester.ensureVisible(find.text('Create task'));
      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();

      expect(
        (await repository.getAll()).single.title,
        'Detailed keyboard test',
      );
      expect(find.text('New task'), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isFalse,
      );
    },
  );

  testWidgets(
    'detailed creation assigns only active Goals; Quick Add is unassigned',
    (tester) async {
      final DateTime now = DateTime(2026, 10, 1);
      final List<Goal> goals = <Goal>[
        _goal('active-goal', 'Active Goal', now),
        _goal(
          'completed-goal',
          'Completed Goal',
          now,
          status: GoalStatus.completed,
        ),
        _goal('archived-goal', 'Archived Goal', now, archivedAt: now),
      ];
      await pumpApp(tester, goals: goals);

      await tester.tap(find.byTooltip('New task with details'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('task-goal-selector')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Active Goal'), findsOneWidget);
      expect(find.text('Completed Goal'), findsNothing);
      expect(find.text('Archived Goal'), findsNothing);
      await tester.tap(find.text('Active Goal'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Goal task');
      await tester.ensureVisible(find.text('Create task'));
      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();

      final Task created = (await repository.getAll()).single;
      expect(created.goalId, 'active-goal');
      expect(created.status, TaskStatus.pending);
      expect(find.text('Goal: Active Goal'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Quick task');
      await tester.tap(find.byTooltip('Add task'));
      await tester.pumpAndSettle();
      final Task quickAdded = (await repository.getAll()).firstWhere(
        (Task task) => task.title == 'Quick task',
      );
      expect(quickAdded.goalId, isNull);
    },
  );

  testWidgets('task editing can reassign and remove a Goal', (tester) async {
    final DateTime now = DateTime(2026, 10, 1);
    final Goal firstGoal = _goal('first-goal', 'First Goal', now);
    final Goal secondGoal = _goal('second-goal', 'Second Goal', now);
    await repository.create(
      TaskDraft(title: 'Reassign task', goalId: firstGoal.id),
    );
    await pumpApp(tester, goals: <Goal>[firstGoal, secondGoal]);

    await tester.tap(find.text('Reassign task'));
    await tester.pumpAndSettle();
    final Finder selector = find.byKey(
      const ValueKey<String>('task-goal-selector'),
    );
    expect(
      tester.widget<DropdownButtonFormField<String?>>(selector).initialValue,
      firstGoal.id,
    );
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Second Goal'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect((await repository.getAll()).single.goalId, secondGoal.id);

    await tester.tap(find.text('Reassign task'));
    await tester.pumpAndSettle();
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('No Goal'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect((await repository.getAll()).single.goalId, isNull);
  });

  testWidgets('editing retained task shows archived Goal as non-selectable', (
    tester,
  ) async {
    final DateTime now = DateTime(2026, 10, 1);
    final Goal archivedGoal = _goal(
      'archived-goal',
      'Past Goal',
      now,
      archivedAt: now,
    );
    await repository.create(
      TaskDraft(title: 'Task with archived Goal', goalId: archivedGoal.id),
    );
    await pumpApp(tester, goals: <Goal>[archivedGoal]);

    await tester.tap(find.text('Task with archived Goal'));
    await tester.pumpAndSettle();
    final Finder selector = find.byKey(
      const ValueKey<String>('task-goal-selector'),
    );
    expect(
      tester.widget<DropdownButtonFormField<String?>>(selector).initialValue,
      archivedGoal.id,
    );
    await tester.tap(selector);
    await tester.pumpAndSettle();
    expect(find.text('Past Goal (Archived)'), findsNWidgets(2));
    expect(find.text('No Goal'), findsOneWidget);
    await tester.tap(find.text('No Goal'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect((await repository.getAll()).single.goalId, isNull);
  });

  testWidgets('failed detailed creation stays open with error feedback', (
    tester,
  ) async {
    repository = _FailingTaskRepository();
    await pumpApp(tester);

    await tester.tap(find.byTooltip('New task with details'));
    await tester.pumpAndSettle();
    final Finder titleInput = find.byType(TextFormField).first;
    await tester.enterText(titleInput, 'Failed detailed task');
    await tester.ensureVisible(find.text('Create task'));
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsWidgets);
    final Finder error = find.textContaining('Create failed');
    expect(error, findsOneWidget);
    await tester.ensureVisible(error);
    expect(
      tester.widget<TextFormField>(titleInput).controller!.text,
      'Failed detailed task',
    );
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('quick-add rejects blank titles', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('Title is required'), findsOneWidget);
    final tasks = await repository.getAll();
    expect(tasks, isEmpty);
  });

  testWidgets('tapping a task opens the edit form', (tester) async {
    await repository.create(const TaskDraft(title: 'Editable'));

    await pumpApp(tester);

    await tester.tap(find.text('Editable'));
    await tester.pumpAndSettle();

    expect(find.text('Edit task'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
  });

  testWidgets('completed and reopened tasks do not expose editing', (
    tester,
  ) async {
    final Task completed = await repository.create(
      const TaskDraft(title: 'Completed locked task'),
    );
    await repository.complete(completed.id);
    final Task reopened = await repository.create(
      const TaskDraft(title: 'Reopened locked task'),
    );
    await repository.complete(reopened.id);
    await repository.reopen(reopened.id);

    await pumpApp(tester);

    for (final Task task in <Task>[completed, reopened]) {
      final Finder row = find.descendant(
        of: find.byKey(ValueKey<String>('task-actions-${task.id}')),
        matching: find.byType(ListTile),
      );
      expect(tester.widget<ListTile>(row).onTap, isNull);
    }
    expect(
      find.byTooltip('Task details locked after completion'),
      findsNWidgets(2),
    );

    await tester.tap(find.text('Reopened locked task'));
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsNothing);
  });

  testWidgets('plan date can be set and cleared without changing due date', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('New task with details'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Plan independently',
    );

    await tester.ensureVisible(find.text('Add plan date'));
    await tester.tap(find.text('Add plan date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add due date'));
    await tester.tap(find.text('Add due date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create task'));
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();

    Task task = (await repository.getAll()).single;
    expect(
      task.plannedDate,
      DateTime(DateTime.now().year, DateTime.now().month, 10),
    );
    expect(
      task.dueDate,
      DateTime(DateTime.now().year, DateTime.now().month, 20),
    );

    await tester.tap(find.text('Plan independently'));
    await tester.pumpAndSettle();
    expect(
      find.text('Plan 10/${DateTime.now().month}/${DateTime.now().year}'),
      findsOneWidget,
    );
    expect(
      find.text('Due 20/${DateTime.now().month}/${DateTime.now().year}'),
      findsWidgets,
    );

    await tester.ensureVisible(find.byTooltip('Clear plan date'));
    await tester.tap(find.byTooltip('Clear plan date'));
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    task = (await repository.getAll()).single;
    expect(task.plannedDate, isNull);
    expect(
      task.dueDate,
      DateTime(DateTime.now().year, DateTime.now().month, 20),
    );
  });

  testWidgets('completing a task toggles its state', (tester) async {
    final Task task = await repository.create(
      const TaskDraft(title: 'Toggle me'),
    );
    final SemanticsHandle semantics = tester.ensureSemantics();

    await pumpApp(tester);

    Checkbox checkbox = tester.widget(find.byType(Checkbox));
    expect(checkbox.value, isFalse);
    expect(checkbox.onChanged, isNotNull);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    Task updated = (await repository.getById(task.id))!;
    expect(updated.isCompleted, isTrue);
    checkbox = tester.widget(find.byType(Checkbox));
    expect(checkbox.value, isTrue);
    expect(checkbox.onChanged, isNull);
    final SemanticsData completedCheckbox = tester
        .getSemantics(find.byType(Checkbox))
        .getSemanticsData();
    expect(completedCheckbox.label, 'Completed Toggle me');
    expect(completedCheckbox.hasAction(SemanticsAction.tap), isFalse);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect((await repository.getById(task.id))!.isCompleted, isTrue);

    await tester.tap(find.byTooltip('Reopen Toggle me'));
    await tester.pumpAndSettle();
    updated = (await repository.getById(task.id))!;
    expect(updated.isCompleted, isFalse);
    expect(updated.areDetailsLocked, isTrue);
    checkbox = tester.widget(find.byType(Checkbox));
    expect(checkbox.value, isFalse);
    expect(checkbox.onChanged, isNotNull);
    expect(find.byTooltip('Reopen Toggle me'), findsNothing);

    semantics.dispose();
  });

  testWidgets('deleting a task requires confirmation', (tester) async {
    await repository.create(const TaskDraft(title: 'Delete me'));

    await pumpApp(tester);

    // Swipe to delete.
    await tester.drag(find.text('Delete me'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    // Confirmation dialog should appear.
    expect(find.text('Delete task?'), findsOneWidget);

    // Cancel.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Delete me'), findsOneWidget);
  });

  testWidgets('confirming deletion removes the task', (tester) async {
    await repository.create(const TaskDraft(title: 'Gone'));

    await pumpApp(tester);

    await tester.drag(find.text('Gone'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Gone'), findsNothing);
    expect(find.text('No active tasks'), findsOneWidget);
  });
}

Goal _goal(
  String id,
  String title,
  DateTime now, {
  GoalStatus status = GoalStatus.active,
  DateTime? archivedAt,
}) => Goal(
  id: id,
  title: title,
  status: status,
  createdAt: now,
  updatedAt: now,
  archivedAt: archivedAt,
);

class _FailingTaskRepository extends FakeTaskRepository {
  @override
  Future<Task> create(TaskDraft draft) async {
    throw StateError('Create failed');
  }
}
