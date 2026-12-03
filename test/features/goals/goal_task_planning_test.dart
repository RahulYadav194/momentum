import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/goals/domain/goal_task_planning.dart';
import 'package:momentum/features/tasks/domain/task.dart';

void main() {
  final DateTime today = DateTime(2026, 11, 30, 23, 59);

  test('classifies pending tasks by local Plan Date only', () {
    final List<Task> tasks = <Task>[
      _task('unplanned', plannedDate: null, dueDate: DateTime(2026, 11, 1)),
      _task(
        'today',
        plannedDate: DateTime(2026, 11, 30, 0, 1),
        dueDate: DateTime(2026, 11, 1),
      ),
      _task(
        'upcoming',
        plannedDate: DateTime(2026, 12, 1),
        dueDate: DateTime(2026, 11, 30),
      ),
      _task(
        'overdue',
        plannedDate: DateTime(2026, 11, 29, 23, 59),
        dueDate: DateTime(2026, 12, 1),
      ),
    ];

    final GoalTaskPlanningSections sections = classifyGoalTasks(
      goalId: 'goal',
      tasks: tasks,
      referenceDate: today,
    );

    expect(_ids(sections.unplanned), <String>['unplanned']);
    expect(_ids(sections.today), <String>['today']);
    expect(_ids(sections.upcoming), <String>['upcoming']);
    expect(_ids(sections.overduePlan), <String>['overdue']);
    expect(sections.pendingCount, 4);
  });

  test('keeps completed tasks out of every planning category', () {
    final List<Task> tasks = <Task>[
      _task(
        'completed-past-plan',
        status: TaskStatus.completed,
        plannedDate: DateTime(2026, 11, 29),
      ),
      _task(
        'completed-today-plan',
        status: TaskStatus.completed,
        plannedDate: DateTime(2026, 11, 30),
      ),
      _task(
        'completed-future-plan',
        status: TaskStatus.completed,
        plannedDate: DateTime(2026, 12, 1),
      ),
      _task('completed-unplanned', status: TaskStatus.completed),
    ];

    final GoalTaskPlanningSections sections = classifyGoalTasks(
      goalId: 'goal',
      tasks: tasks,
      referenceDate: today,
    );

    expect(_ids(sections.completed), <String>[
      'completed-past-plan',
      'completed-today-plan',
      'completed-future-plan',
      'completed-unplanned',
    ]);
    expect(sections.pendingCount, 0);
    expect(sections.unplanned, isEmpty);
    expect(sections.today, isEmpty);
    expect(sections.upcoming, isEmpty);
    expect(sections.overduePlan, isEmpty);
  });

  test('excludes retained tasks and tasks associated with other Goals', () {
    final GoalTaskPlanningSections sections = classifyGoalTasks(
      goalId: 'goal',
      tasks: <Task>[
        _task('active'),
        _task('archived', archivedAt: today),
        _task('deleted', deletedAt: today),
        _task('other-goal', goalId: 'another-goal'),
      ],
      referenceDate: today,
    );

    expect(sections.pendingCount, 1);
    expect(_ids(sections.retained), <String>['archived', 'deleted']);
    expect(_ids(sections.unplanned), <String>['active']);
  });

  test('deduplicates task IDs and classification is repeatable', () {
    final Task task = _task('same-id', plannedDate: DateTime(2026, 11, 30));
    final List<Task> input = <Task>[task, task];
    final GoalTaskPlanningSections first = classifyGoalTasks(
      goalId: 'goal',
      tasks: input,
      referenceDate: today,
    );
    final GoalTaskPlanningSections second = classifyGoalTasks(
      goalId: 'goal',
      tasks: input,
      referenceDate: today,
    );

    expect(first.pendingCount, 1);
    expect(_ids(first.today), <String>['same-id']);
    expect(_ids(first.today), _ids(second.today));
  });

  test('sorts newest creation first and breaks ties by ID', () {
    final List<Task> tasks = <Task>[
      _task('b', createdAt: DateTime(2026, 11, 30, 10)),
      _task('c', createdAt: DateTime(2026, 11, 30, 11)),
      _task('a', createdAt: DateTime(2026, 11, 30, 10)),
    ];

    expect(
      _ids(sortGoalTasks(tasks, GoalTaskSort.newestCreatedFirst)),
      <String>['c', 'a', 'b'],
    );
  });

  test('sorts Plan Date ascending with missing dates last and stable ties', () {
    final List<Task> tasks = <Task>[
      _task('missing'),
      _task('later', plannedDate: DateTime(2026, 12, 2)),
      _task('same-b', plannedDate: DateTime(2026, 12, 1, 18)),
      _task('same-a', plannedDate: DateTime(2026, 12, 1, 1)),
    ];

    expect(_ids(sortGoalTasks(tasks, GoalTaskSort.planDateAscending)), <String>[
      'same-a',
      'same-b',
      'later',
      'missing',
    ]);
  });

  test('sorts Due Date ascending with missing dates last and stable ties', () {
    final List<Task> tasks = <Task>[
      _task('missing'),
      _task('later', dueDate: DateTime(2026, 12, 2)),
      _task('same-b', dueDate: DateTime(2026, 12, 1, 18)),
      _task('same-a', dueDate: DateTime(2026, 12, 1, 1)),
    ];

    expect(_ids(sortGoalTasks(tasks, GoalTaskSort.dueDateAscending)), <String>[
      'same-a',
      'same-b',
      'later',
      'missing',
    ]);
  });

  test('sorting operates on a copy and does not mutate repository order', () {
    final List<Task> tasks = <Task>[
      _task('later', plannedDate: DateTime(2026, 12, 2)),
      _task('earlier', plannedDate: DateTime(2026, 12, 1)),
    ];

    final List<Task> sorted = sortGoalTasks(
      tasks,
      GoalTaskSort.planDateAscending,
    );

    expect(_ids(tasks), <String>['later', 'earlier']);
    expect(_ids(sorted), <String>['earlier', 'later']);
    expect(identical(sorted, tasks), isFalse);
  });
}

Task _task(
  String id, {
  String goalId = 'goal',
  TaskStatus status = TaskStatus.pending,
  DateTime? plannedDate,
  DateTime? dueDate,
  DateTime? createdAt,
  DateTime? archivedAt,
  DateTime? deletedAt,
}) => Task(
  id: id,
  title: id,
  goalId: goalId,
  status: status,
  priority: TaskPriority.medium,
  plannedDate: plannedDate,
  dueDate: dueDate,
  createdAt: createdAt ?? DateTime(2026, 11, 1),
  updatedAt: DateTime(2026, 11, 1),
  archivedAt: archivedAt,
  deletedAt: deletedAt,
);

List<String> _ids(List<Task> tasks) =>
    tasks.map((Task task) => task.id).toList();
