import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/app/router.dart';
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/calendar/calendar_page.dart';
import 'package:momentum/features/calendar/domain/calendar_agenda.dart';
import 'package:momentum/features/goals/data/goal_providers.dart';
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/tasks/data/task_providers.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

import '../../helpers/fake_task_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime fixedToday = DateTime(2026, 3, 15, 12);

  Future<void> pumpCalendar(
    WidgetTester tester, {
    FakeTaskRepository? repository,
    Stream<List<Task>> Function()? taskStream,
    Stream<List<TaskHistoryEntry>> Function()? historyStream,
    List<Goal> goals = const <Goal>[],
    bool settle = true,
    ThemeMode themeMode = ThemeMode.light,
    DateTime Function()? clock,
    Size size = const Size(400, 800),
    TextScaler? textScaler,
  }) async {
    final FakeTaskRepository activeRepository =
        repository ?? FakeTaskRepository();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(activeRepository),
          taskListProvider.overrideWith(
            (Ref ref) => taskStream?.call() ?? activeRepository.watchAll(),
          ),
          calendarHistoryProvider.overrideWith(
            (Ref ref) =>
                historyStream?.call() ??
                activeRepository.watchAllHistoryWithTaskTitles(),
          ),
          goalListProvider.overrideWith((Ref ref) => Stream.value(goals)),
        ],
        child: MaterialApp(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.dark,
            ),
          ),
          themeMode: themeMode,
          home: CalendarPage(clock: clock ?? () => fixedToday),
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: textScaler ?? TextScaler.noScaling),
            child: child!,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
  }

  testWidgets('task loading keeps available Calendar history visible', (
    tester,
  ) async {
    final Task task = _task(
      id: 'history-while-tasks-load',
      title: 'History while tasks load',
      plannedDate: DateTime(2026, 3, 15),
      status: TaskStatus.completed,
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
      history: <TaskHistoryEvent>[
        _completedEvent(task.id, DateTime(2026, 3, 15, 14)),
      ],
      clock: () => fixedToday,
    );
    final StreamController<List<Task>> taskController =
        StreamController<List<Task>>();
    addTearDown(taskController.close);

    await pumpCalendar(
      tester,
      repository: repository,
      taskStream: () => taskController.stream,
      settle: false,
    );

    expect(find.text('Loading tasks'), findsOneWidget);
    expect(find.text('March 2026'), findsOneWidget);
    final String historyOnlyDateLabel = tester
        .getSemantics(
          find.byKey(const ValueKey<String>('calendar-date-2026-3-15')),
        )
        .getSemanticsData()
        .label;
    expect(historyOnlyDateLabel, contains('1 history event'));
    expect(historyOnlyDateLabel, isNot(contains('planned task')));
    expect(find.text('Nothing scheduled for this date'), findsNothing);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('History while tasks load'), findsOneWidget);

    taskController.add(<Task>[task]);
    await tester.pumpAndSettle();
    expect(find.text('Loading tasks'), findsNothing);
    expect(find.text('History while tasks load'), findsWidgets);
    repository.dispose();
  });

  testWidgets('history loading keeps available Calendar tasks visible', (
    tester,
  ) async {
    final Task task = _task(
      id: 'tasks-while-history-loads',
      title: 'Task while history loads',
      plannedDate: DateTime(2026, 3, 15),
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
      clock: () => fixedToday,
    );
    final StreamController<List<TaskHistoryEntry>> historyController =
        StreamController<List<TaskHistoryEntry>>();
    addTearDown(historyController.close);

    await pumpCalendar(
      tester,
      repository: repository,
      historyStream: () => historyController.stream,
      settle: false,
    );

    expect(find.text('Loading history'), findsOneWidget);
    expect(find.text('March 2026'), findsOneWidget);
    final String taskOnlyDateLabel = tester
        .getSemantics(
          find.byKey(const ValueKey<String>('calendar-date-2026-3-15')),
        )
        .getSemanticsData()
        .label;
    expect(taskOnlyDateLabel, contains('1 planned task'));
    expect(taskOnlyDateLabel, isNot(contains('history event')));
    expect(find.text('Nothing scheduled for this date'), findsNothing);
    expect(find.text(task.title), findsOneWidget);

    historyController.add(<TaskHistoryEntry>[]);
    await tester.pumpAndSettle();
    expect(find.text('Loading history'), findsNothing);
    expect(find.text(task.title), findsOneWidget);
    repository.dispose();
  });

  testWidgets('task failure preserves history and retries only tasks', (
    tester,
  ) async {
    final Task task = _task(
      id: 'history-after-task-error',
      title: 'History after task error',
      plannedDate: DateTime(2026, 3, 15),
      status: TaskStatus.completed,
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
      history: <TaskHistoryEvent>[
        _completedEvent(task.id, DateTime(2026, 3, 15, 14)),
      ],
      clock: () => fixedToday,
    );
    int taskLoads = 0;
    int historyLoads = 0;

    await pumpCalendar(
      tester,
      repository: repository,
      taskStream: () {
        taskLoads++;
        return taskLoads == 1
            ? Stream<List<Task>>.error(StateError('private task details'))
            : repository.watchAll();
      },
      historyStream: () {
        historyLoads++;
        return repository.watchAllHistoryWithTaskTitles();
      },
    );

    expect(
      find.text('Could not load tasks. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private task details'), findsNothing);
    expect(find.text('History'), findsOneWidget);
    expect(find.text(task.title), findsOneWidget);
    expect(find.text('Retry tasks'), findsOneWidget);

    await tester.ensureVisible(find.text('Retry tasks'));
    await tester.tap(find.text('Retry tasks'));
    await tester.pumpAndSettle();

    expect(taskLoads, 2);
    expect(historyLoads, 1);
    expect(find.text('Could not load tasks. Please try again.'), findsNothing);
    expect(find.text(task.title), findsWidgets);
    repository.dispose();
  });

  testWidgets('history failure preserves tasks and retries only history', (
    tester,
  ) async {
    final Task task = _task(
      id: 'task-after-history-error',
      title: 'Task after history error',
      plannedDate: DateTime(2026, 3, 15),
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
      clock: () => fixedToday,
    );
    int taskLoads = 0;
    int historyLoads = 0;

    await pumpCalendar(
      tester,
      repository: repository,
      taskStream: () {
        taskLoads++;
        return repository.watchAll();
      },
      historyStream: () {
        historyLoads++;
        return historyLoads == 1
            ? Stream<List<TaskHistoryEntry>>.error(
                StateError('private history details'),
              )
            : repository.watchAllHistoryWithTaskTitles();
      },
    );

    expect(
      find.text('Could not load history. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private history details'), findsNothing);
    expect(find.text('March 2026'), findsOneWidget);
    expect(find.text(task.title), findsOneWidget);
    expect(find.text('Retry history'), findsOneWidget);

    await tester.ensureVisible(find.text('Retry history'));
    await tester.tap(find.text('Retry history'));
    await tester.pumpAndSettle();

    expect(historyLoads, 2);
    expect(taskLoads, 1);
    expect(
      find.text('Could not load history. Please try again.'),
      findsNothing,
    );
    expect(find.text(task.title), findsOneWidget);
    repository.dispose();
  });

  testWidgets('renders, navigates months, and returns to today', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await pumpCalendar(tester, repository: repository);
    expect(find.text('March 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('February 2026'), findsOneWidget);
    expect(
      tester
          .getSemantics(
            find.byKey(const ValueKey<String>('calendar-date-2026-2-15')),
          )
          .getSemanticsData()
          .flagsCollection
          .isSelected
          .name,
      'isTrue',
    );

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('March 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('April 2026'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('March 2026'), findsOneWidget);
    repository.dispose();
  });

  testWidgets('Calendar history shows Goal changes and safe name fallbacks', (
    tester,
  ) async {
    final Goal firstGoal = _goal('first-goal', 'First Goal');
    final Goal secondGoal = _goal('second-goal', 'Second Goal');
    final Task task = _task(
      id: 'goal-context-task',
      title: 'Goal context task',
      plannedDate: DateTime(2026, 3, 15),
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
      history: <TaskHistoryEvent>[
        TaskHistoryEvent(
          id: 'created-with-goal',
          taskId: task.id,
          eventType: TaskHistoryEventType.created,
          occurredAt: DateTime(2026, 3, 15, 9),
          newGoalId: firstGoal.id,
        ),
        TaskHistoryEvent(
          id: 'goal-change',
          taskId: task.id,
          eventType: TaskHistoryEventType.goalChanged,
          occurredAt: DateTime(2026, 3, 15, 10),
          previousGoalId: firstGoal.id,
          newGoalId: secondGoal.id,
        ),
        TaskHistoryEvent(
          id: 'missing-goal-change',
          taskId: task.id,
          eventType: TaskHistoryEventType.goalChanged,
          occurredAt: DateTime(2026, 3, 15, 11),
          previousGoalId: secondGoal.id,
          newGoalId: 'missing-goal',
        ),
      ],
      clock: () => fixedToday,
    );
    await pumpCalendar(
      tester,
      repository: repository,
      goals: <Goal>[firstGoal, secondGoal],
    );
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('Goal context task · Goal: First Goal'), findsOneWidget);
    expect(
      find.text('Goal context task · First Goal → Second Goal'),
      findsOneWidget,
    );
    expect(
      find.text('Goal context task · Second Goal → Unavailable Goal'),
      findsOneWidget,
    );
    expect(find.textContaining('Goal changed ·'), findsNWidgets(2));
    repository.dispose();
  });

  testWidgets('archived task title remains available in calendar history', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository(
      clock: () => fixedToday,
    );
    final Task task = await repository.create(
      TaskDraft(
        title: 'Archived task title',
        plannedDate: DateTime(2026, 3, 15),
      ),
    );
    await repository.complete(task.id);
    await repository.archive(task.id);

    await pumpCalendar(tester, repository: repository);

    expect(find.text('History'), findsOneWidget);
    expect(find.textContaining('Archived ·'), findsOneWidget);
    expect(find.text('Planned'), findsNothing);
    expect(find.text('Archived task title'), findsAtLeastNWidgets(1));
    expect(
      find.widgetWithText(ListTile, 'Archived task title'),
      findsAtLeastNWidgets(1),
    );
    repository.dispose();
  });

  testWidgets('soft-deleted task title remains available in calendar history', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository(
      clock: () => fixedToday,
    );
    final Task task = await repository.create(
      TaskDraft(
        title: 'Soft-deleted task title',
        plannedDate: DateTime(2026, 3, 15),
      ),
    );
    await repository.delete(task.id);

    await pumpCalendar(tester, repository: repository);

    expect(find.text('History'), findsOneWidget);
    expect(find.textContaining('Deleted ·'), findsOneWidget);
    expect(find.text('Planned'), findsNothing);
    expect(
      find.widgetWithText(ListTile, 'Soft-deleted task title'),
      findsAtLeastNWidgets(1),
    );
    repository.dispose();
  });

  testWidgets('renaming an active task updates every earlier history title', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository(
      clock: () => fixedToday,
    );
    final Task task = await repository.create(
      TaskDraft(
        title: 'Original task title',
        plannedDate: DateTime(2026, 3, 15),
      ),
    );
    await repository.update(
      task.id,
      const TaskUpdate(title: 'Current task title'),
    );

    await pumpCalendar(tester, repository: repository);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    for (final String action in <String>['Created', 'Planned']) {
      final Finder historyRow = find.ancestor(
        of: find.textContaining('$action ·'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(
          of: historyRow,
          matching: find.text('Current task title'),
        ),
        findsOneWidget,
      );
    }
    expect(find.text('Original task title'), findsNothing);
    repository.dispose();
  });

  testWidgets('renders all October 2026 dates in a fixed six-week grid', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      clock: () => DateTime(2026, 10, 15),
    );

    final Finder grid = find.byKey(
      const ValueKey<String>('calendar-month-grid'),
    );
    final Rect gridRect = tester.getRect(grid);
    final List<DateTime> monthDates = calendarMonthDates(
      DateTime(2026, 10),
    ).where((DateTime date) => date.month == 10).toList();
    expect(monthDates, hasLength(31));
    expect(
      tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,
      42,
    );
    final List<DateTime> allDates = calendarMonthDates(DateTime(2026, 10));
    expect(allDates.first.weekday, DateTime.monday);
    final Set<double> rowTops = <double>{};
    final List<Rect> cells = <Rect>[];
    for (final DateTime date in allDates) {
      final Rect cell = tester.getRect(
        find.byKey(
          ValueKey<String>(
            'calendar-date-${date.year}-${date.month}-${date.day}',
          ),
        ),
      );
      cells.add(cell);
      rowTops.add(cell.top);
      expect(cell.height, greaterThanOrEqualTo(48));
    }
    expect(rowTops, hasLength(6));
    for (int row = 0; row < 6; row++) {
      expect(
        cells.skip(row * 7).take(7).map((Rect cell) => cell.top).toSet(),
        hasLength(1),
      );
    }
    for (final DateTime date in monthDates) {
      final Rect dateRect = tester.getRect(
        find.byKey(
          ValueKey<String>(
            'calendar-date-${date.year}-${date.month}-${date.day}',
          ),
        ),
      );
      expect(dateRect.top, greaterThanOrEqualTo(gridRect.top));
      expect(dateRect.bottom, lessThanOrEqualTo(gridRect.bottom));
    }

    repository.dispose();
  });

  testWidgets('renders every February 2026 date in the grid', (tester) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      clock: () => DateTime(2026, 2, 15),
    );
    expect(
      tester
          .widget<GridView>(
            find.byKey(const ValueKey<String>('calendar-month-grid')),
          )
          .childrenDelegate
          .estimatedChildCount,
      42,
    );
    expect(
      find.byKey(const ValueKey<String>('calendar-date-2026-2-28')),
      findsOneWidget,
    );
    final Rect gridRect = tester.getRect(
      find.byKey(const ValueKey<String>('calendar-month-grid')),
    );
    for (int day = 1; day <= 28; day++) {
      final Rect dateRect = tester.getRect(
        find.byKey(ValueKey<String>('calendar-date-2026-2-$day')),
      );
      expect(dateRect.top, greaterThanOrEqualTo(gridRect.top));
      expect(dateRect.bottom, lessThanOrEqualTo(gridRect.bottom));
    }
    repository.dispose();
  });

  testWidgets('renders leap day in February 2024', (tester) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      clock: () => DateTime(2024, 2, 15),
    );

    expect(
      tester
          .widget<GridView>(
            find.byKey(const ValueKey<String>('calendar-month-grid')),
          )
          .childrenDelegate
          .estimatedChildCount,
      42,
    );
    expect(
      find.byKey(const ValueKey<String>('calendar-date-2024-2-29')),
      findsOneWidget,
    );
    repository.dispose();
  });

  testWidgets('adjacent dates are muted and selecting one changes month', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await pumpCalendar(tester, repository: repository);
    final Finder adjacentDate = find.byKey(
      const ValueKey<String>('calendar-date-2026-2-28'),
    );

    expect(adjacentDate, findsOneWidget);
    await tester.tap(adjacentDate);
    await tester.pumpAndSettle();

    expect(find.text('February 2026'), findsOneWidget);
    expect(
      tester
          .getSemantics(adjacentDate)
          .getSemanticsData()
          .flagsCollection
          .isSelected
          .name,
      'isTrue',
    );
    repository.dispose();
  });

  testWidgets('grid dimensions stay constant across month navigation', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await pumpCalendar(tester, repository: repository);
    final Finder grid = find.byKey(
      const ValueKey<String>('calendar-month-grid'),
    );
    final Size marchSize = tester.getSize(grid);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(tester.getSize(grid), marchSize);
    expect(marchSize.height, 6 * 48);
    repository.dispose();
  });

  testWidgets('today and selected date are identified accessibly', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pumpCalendar(tester, repository: repository);

    final SemanticsData today = tester
        .getSemantics(
          find.byKey(const ValueKey<String>('calendar-date-2026-3-15')),
        )
        .getSemanticsData();
    expect(today.flagsCollection.isSelected.name, 'isTrue');
    expect(today.label, contains('today'));

    await tester.tap(find.text('14'));
    await tester.pumpAndSettle();
    final SemanticsData selected = tester
        .getSemantics(
          find.byKey(const ValueKey<String>('calendar-date-2026-3-14')),
        )
        .getSemanticsData();
    expect(selected.flagsCollection.isSelected.name, 'isTrue');

    final SemanticsData unselectedToday = tester
        .getSemantics(
          find.byKey(const ValueKey<String>('calendar-date-2026-3-15')),
        )
        .getSemanticsData();
    expect(unselectedToday.flagsCollection.isSelected.name, 'isFalse');
    expect(unselectedToday.label, contains('today'));
    semantics.dispose();
    repository.dispose();
  });

  testWidgets('date semantics describe activity counts and empty dates', (
    tester,
  ) async {
    final DateTime today = DateTime(2026, 3, 15);
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[
        _task(
          id: 'planned-and-due',
          title: 'Planned and due',
          plannedDate: today,
          dueDate: today,
        ),
        _task(id: 'planned', title: 'Planned', plannedDate: today),
        _task(id: 'due', title: 'Due', dueDate: today),
      ],
      history: <TaskHistoryEvent>[
        _completedEvent('planned-and-due', DateTime(2026, 3, 15, 9)),
        _completedEvent('planned', DateTime(2026, 3, 15, 10)),
      ],
    );
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pumpCalendar(tester, repository: repository);

    final Finder todayCell = find.byKey(
      const ValueKey<String>('calendar-date-2026-3-15'),
    );
    final SemanticsData todayData = tester
        .getSemantics(todayCell)
        .getSemanticsData();
    expect(
      todayData.label,
      'Sunday, March 15, 2026, today, 2 planned tasks, '
      '2 due tasks, 2 history events',
    );
    expect(todayData.flagsCollection.isSelected.name, 'isTrue');
    expect(todayData.hasAction(SemanticsAction.tap), isTrue);

    final Finder emptyCell = find.byKey(
      const ValueKey<String>('calendar-date-2026-3-14'),
    );
    final SemanticsData emptyData = tester
        .getSemantics(emptyCell)
        .getSemanticsData();
    expect(
      emptyData.label,
      'Saturday, March 14, 2026, 0 planned tasks, '
      '0 due tasks, 0 history events',
    );
    expect(emptyData.flagsCollection.isSelected.name, 'isFalse');

    await tester.tap(emptyCell);
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(emptyCell)
          .getSemanticsData()
          .flagsCollection
          .isSelected
          .name,
      'isTrue',
    );
    semantics.dispose();
    repository.dispose();
  });

  testWidgets('Calendar handles narrow layout and large text scaling', (
    tester,
  ) async {
    final Task task = _task(
      id: 'narrow',
      title: 'Narrow metadata',
      plannedDate: DateTime(2026, 3, 15),
      dueDate: DateTime(2026, 3, 20),
      priority: TaskPriority.high,
      status: TaskStatus.completed,
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
    );
    await pumpCalendar(
      tester,
      repository: repository,
      size: const Size(320, 800),
      textScaler: const TextScaler.linear(2),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Narrow metadata'), findsOneWidget);
    expect(find.byTooltip('Reopen Narrow metadata'), findsOneWidget);
    expect(find.textContaining('Planned '), findsOneWidget);
    expect(find.textContaining('Due '), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(
      tester
          .widget<GridView>(
            find.byKey(const ValueKey<String>('calendar-month-grid')),
          )
          .childrenDelegate
          .estimatedChildCount,
      42,
    );
    for (final DateTime date in calendarMonthDates(DateTime(2026, 3))) {
      expect(
        tester
            .getSize(
              find.byKey(
                ValueKey<String>(
                  'calendar-date-${date.year}-${date.month}-${date.day}',
                ),
              ),
            )
            .height,
        greaterThanOrEqualTo(48),
      );
    }
    repository.dispose();
  });

  testWidgets(
    'shows selected-date agenda, status, and deleted history fallback',
    (tester) async {
      final Task planned = _task(
        id: 'planned',
        title: 'Planned today',
        plannedDate: DateTime(2026, 3, 15),
        dueDate: DateTime(2026, 3, 15),
        priority: TaskPriority.high,
      );
      final Task due = _task(
        id: 'due',
        title: 'Due today',
        dueDate: DateTime(2026, 3, 15),
      );
      final Task completed = _task(
        id: 'completed',
        title: 'Completed task',
        plannedDate: DateTime(2026, 3, 15),
        status: TaskStatus.completed,
      );
      final FakeTaskRepository repository = FakeTaskRepository(
        tasks: <Task>[planned, due, completed],
        history: <TaskHistoryEvent>[
          _completedEvent('completed', DateTime(2026, 3, 15, 14, 23)),
          _completedEvent('deleted-id', DateTime(2026, 3, 15, 15, 7)),
        ],
      );

      await pumpCalendar(tester, repository: repository);

      expect(find.text('Planned'), findsOneWidget);
      expect(find.text('Due'), findsOneWidget);
      expect(find.text('Planned today'), findsOneWidget);
      expect(find.text('Due today'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>('calendar-planned-indicator-2026-3-15'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('calendar-due-indicator-2026-3-15')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('calendar-history-indicator-2026-3-15'),
        ),
        findsOneWidget,
      );
      final Finder plannedTile = find.ancestor(
        of: find.text('Planned today'),
        matching: find.byType(ListTile),
      );
      final String formattedDate = MaterialLocalizations.of(
        tester.element(plannedTile),
      ).formatMediumDate(DateTime(2026, 3, 15));
      final Finder dateSummary = find.descendant(
        of: plannedTile,
        matching: find.text('Planned $formattedDate'),
      );
      expect(dateSummary, findsOneWidget);
      expect(
        find.descendant(
          of: plannedTile,
          matching: find.text('Due $formattedDate'),
        ),
        findsOneWidget,
      );
      expect(find.text('High'), findsOneWidget);
      expect(tester.widget<Text>(dateSummary).data, 'Planned $formattedDate');
      expect(find.text('Completed task'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('History'), findsOneWidget);
      expect(find.textContaining('Completed · 2:23 PM'), findsOneWidget);
      final Finder completedHistoryRow = find.ancestor(
        of: find.textContaining('Completed · 2:23 PM'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(
          of: completedHistoryRow,
          matching: find.text('Completed task'),
        ),
        findsOneWidget,
      );
      final Finder deletedHistoryRow = find.ancestor(
        of: find.textContaining('Completed · 3:07 PM'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(
          of: deletedHistoryRow,
          matching: find.text('Deleted task'),
        ),
        findsOneWidget,
      );
      repository.dispose();
    },
  );

  testWidgets('creates a task with the selected date as its plan date', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository(
      clock: () => fixedToday,
    );
    await pumpCalendar(tester, repository: repository);
    await tester.tap(find.text('Plan task'));
    await tester.pumpAndSettle();

    expect(find.text('Plan 15/3/2026'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'New planned task',
    );
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();

    final List<Task> tasks = await repository.getAll();
    expect(tasks.single.title, 'New planned task');
    expect(tasks.single.plannedDate, DateTime(2026, 3, 15));
    repository.dispose();
  });

  testWidgets('completes and reopens tasks through the repository', (
    tester,
  ) async {
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[
        _task(
          id: 'toggle',
          title: 'Toggle me',
          plannedDate: DateTime(2026, 3, 15),
        ),
      ],
      clock: () => fixedToday,
    );
    await pumpCalendar(tester, repository: repository);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect((await repository.getById('toggle'))!.status, TaskStatus.completed);
    final Checkbox completedCheckbox = tester.widget(
      find.byType(Checkbox).first,
    );
    expect(completedCheckbox.value, isTrue);
    expect(completedCheckbox.onChanged, isNull);

    await tester.tap(find.byTooltip('Reopen Toggle me'));
    await tester.pumpAndSettle();
    final Task reopened = (await repository.getById('toggle'))!;
    expect(reopened.status, TaskStatus.pending);
    expect(reopened.areDetailsLocked, isTrue);
    repository.dispose();
  });

  testWidgets('reopened task remains locked in the calendar agenda', (
    tester,
  ) async {
    final Task task = _task(
      id: 'locked-calendar',
      title: 'Locked calendar task',
      plannedDate: DateTime(2026, 3, 15),
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
      clock: () => fixedToday,
    );
    await repository.complete(task.id);
    await repository.reopen(task.id);

    await pumpCalendar(tester, repository: repository);

    final Finder row = find
        .ancestor(of: find.text(task.title), matching: find.byType(ListTile))
        .last;
    expect(tester.widget<ListTile>(row).onTap, isNull);
    expect(
      find.byTooltip('Task details locked after completion'),
      findsOneWidget,
    );
    final Checkbox checkbox = tester.widget(find.byType(Checkbox).first);
    expect(checkbox.value, isFalse);
    expect(checkbox.onChanged, isNotNull);
    expect(find.byTooltip('Reopen Locked calendar task'), findsNothing);
    repository.dispose();
  });

  testWidgets('editing a plan date does not change the due date', (
    tester,
  ) async {
    final Task task = _task(
      id: 'independent-dates',
      title: 'Independent dates',
      plannedDate: DateTime(2026, 3, 15),
      dueDate: DateTime(2026, 3, 20),
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
      clock: () => fixedToday,
    );
    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.text('Independent dates'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Clear plan date'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    final Task updated = (await repository.getById(task.id))!;
    expect(updated.plannedDate, isNull);
    expect(updated.dueDate, DateTime(2026, 3, 20));
    repository.dispose();
  });

  testWidgets('shows an empty state and renders in dark theme', (tester) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      themeMode: ThemeMode.dark,
    );

    expect(find.text('Nothing scheduled for this date'), findsOneWidget);
    expect(
      find.text('No tasks or history are recorded for this date.'),
      findsOneWidget,
    );
    expect(find.text('History'), findsNothing);
    expect(find.text('Plan a task'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Calendar'))).brightness,
      Brightness.dark,
    );
    repository.dispose();
  });

  testWidgets('shows an explicit empty history state alongside tasks', (
    tester,
  ) async {
    final Task task = _task(
      id: 'without-history',
      title: 'Task without history today',
      plannedDate: DateTime(2026, 3, 15),
    );
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[task],
      clock: () => fixedToday,
    );

    await pumpCalendar(tester, repository: repository);

    expect(find.text(task.title), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('No history recorded for this date.'), findsOneWidget);
    expect(find.text('Nothing scheduled for this date'), findsNothing);
    repository.dispose();
  });

  testWidgets('renders in light theme', (tester) async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await pumpCalendar(tester, repository: repository);

    expect(
      Theme.of(tester.element(find.text('Calendar'))).brightness,
      Brightness.light,
    );
    expect(find.text('Nothing scheduled for this date'), findsOneWidget);
    repository.dispose();
  });

  testWidgets('Calendar history streams completion and reopening from Tasks', (
    tester,
  ) async {
    final DateTime now = DateTime.now();
    final DateTime today = calendarDateOnly(now);
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[
        _task(
          id: 'cross-screen',
          title: 'Update from Tasks',
          plannedDate: today,
        ),
      ],
      clock: () => now,
    );
    await _pumpRoutedApp(tester, repository);

    await _tapDestination(tester, 'Tasks');
    await tester.tap(find.text('Update from Tasks'));
    await tester.pumpAndSettle();
    final Finder planDate = find.text(
      'Plan ${today.day}/${today.month}/${today.year}',
    );
    await tester.ensureVisible(planDate);
    await tester.tap(planDate);
    await tester.pumpAndSettle();
    final DateTime nextDate = today.add(const Duration(days: 1));
    await tester.tap(find.text('${nextDate.day}').first);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reopen Update from Tasks'));
    await tester.pumpAndSettle();
    await _tapDestination(tester, 'Today');
    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Plan changed ·'), findsOneWidget);
    expect(find.textContaining('Completed ·'), findsOneWidget);
    expect(find.textContaining('Reopened ·'), findsOneWidget);
    expect(
      find.byKey(
        ValueKey<String>(
          'calendar-history-indicator-${today.year}-${today.month}-${today.day}',
        ),
      ),
      findsOneWidget,
    );
    repository.dispose();
  });

  testWidgets('Calendar history streams deletion performed from Tasks', (
    tester,
  ) async {
    final DateTime now = DateTime.now();
    final DateTime today = calendarDateOnly(now);
    final FakeTaskRepository repository = FakeTaskRepository(
      tasks: <Task>[
        _task(
          id: 'deleted-from-tasks',
          title: 'Delete from Tasks',
          plannedDate: today,
        ),
      ],
      clock: () => now,
    );
    await _pumpRoutedApp(tester, repository);

    await _tapDestination(tester, 'Tasks');
    await tester.drag(find.text('Delete from Tasks'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    await _tapDestination(tester, 'Today');
    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Deleted ·'), findsOneWidget);
    expect(
      find.byKey(
        ValueKey<String>(
          'calendar-history-indicator-${today.year}-${today.month}-${today.day}',
        ),
      ),
      findsOneWidget,
    );
    repository.dispose();
  });
}

Future<void> _pumpRoutedApp(
  WidgetTester tester,
  FakeTaskRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        taskRepositoryProvider.overrideWithValue(repository),
        taskListProvider.overrideWith((Ref ref) => repository.watchAll()),
        goalListProvider.overrideWith(
          (Ref ref) => Stream<List<Goal>>.value(const <Goal>[]),
        ),
      ],
      child: MaterialApp.router(routerConfig: createRouter()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapDestination(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Task _task({
  required String id,
  required String title,
  DateTime? plannedDate,
  DateTime? dueDate,
  TaskPriority priority = TaskPriority.medium,
  TaskStatus status = TaskStatus.pending,
}) {
  final DateTime now = DateTime(2026, 3, 1);
  return Task(
    id: id,
    title: title,
    status: status,
    priority: priority,
    plannedDate: plannedDate,
    dueDate: dueDate,
    createdAt: now,
    updatedAt: now,
    completedAt: status == TaskStatus.completed ? now : null,
  );
}

Goal _goal(String id, String title) {
  final DateTime now = DateTime(2026, 3, 1);
  return Goal(
    id: id,
    title: title,
    status: GoalStatus.active,
    createdAt: now,
    updatedAt: now,
  );
}

TaskHistoryEvent _completedEvent(String taskId, DateTime occurredAt) =>
    TaskHistoryEvent(
      id: 'event-$taskId',
      taskId: taskId,
      eventType: TaskHistoryEventType.completed,
      occurredAt: occurredAt,
    );
