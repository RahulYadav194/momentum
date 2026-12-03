import '../../tasks/domain/task.dart';

enum GoalTaskPlanningCategory { unplanned, today, upcoming, overduePlan }

enum GoalTaskSort { newestCreatedFirst, planDateAscending, dueDateAscending }

class GoalTaskPlanningSections {
  const GoalTaskPlanningSections({
    required this.unplanned,
    required this.today,
    required this.upcoming,
    required this.overduePlan,
    required this.completed,
    required this.retained,
  });

  final List<Task> unplanned;
  final List<Task> today;
  final List<Task> upcoming;
  final List<Task> overduePlan;
  final List<Task> completed;
  final List<Task> retained;

  int get pendingCount =>
      unplanned.length + today.length + upcoming.length + overduePlan.length;

  List<Task> tasksFor(GoalTaskPlanningCategory category) => switch (category) {
    GoalTaskPlanningCategory.unplanned => unplanned,
    GoalTaskPlanningCategory.today => today,
    GoalTaskPlanningCategory.upcoming => upcoming,
    GoalTaskPlanningCategory.overduePlan => overduePlan,
  };
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

GoalTaskPlanningSections classifyGoalTasks({
  required String goalId,
  required Iterable<Task> tasks,
  required DateTime referenceDate,
}) {
  final Set<String> seenIds = <String>{};
  final List<Task> unplanned = <Task>[];
  final List<Task> today = <Task>[];
  final List<Task> upcoming = <Task>[];
  final List<Task> overduePlan = <Task>[];
  final List<Task> completed = <Task>[];
  final List<Task> retained = <Task>[];
  final DateTime currentDate = _dateOnly(referenceDate);

  for (final Task task in tasks) {
    if (task.goalId != goalId || !seenIds.add(task.id)) continue;
    if (task.archivedAt != null || task.deletedAt != null) {
      retained.add(task);
      continue;
    }

    switch (task.status) {
      case TaskStatus.completed:
        completed.add(task);
      case TaskStatus.pending:
        final DateTime? plannedDate = task.plannedDate == null
            ? null
            : _dateOnly(task.plannedDate!);
        if (plannedDate == null) {
          unplanned.add(task);
        } else if (plannedDate.isBefore(currentDate)) {
          overduePlan.add(task);
        } else if (plannedDate.isAfter(currentDate)) {
          upcoming.add(task);
        } else {
          today.add(task);
        }
    }
  }

  return GoalTaskPlanningSections(
    unplanned: List<Task>.unmodifiable(unplanned),
    today: List<Task>.unmodifiable(today),
    upcoming: List<Task>.unmodifiable(upcoming),
    overduePlan: List<Task>.unmodifiable(overduePlan),
    completed: List<Task>.unmodifiable(completed),
    retained: List<Task>.unmodifiable(retained),
  );
}

List<Task> sortGoalTasks(Iterable<Task> tasks, GoalTaskSort sort) {
  final List<Task> sorted = List<Task>.of(tasks);
  sorted.sort((Task first, Task second) {
    final int comparison = switch (sort) {
      GoalTaskSort.newestCreatedFirst => second.createdAt.compareTo(
        first.createdAt,
      ),
      GoalTaskSort.planDateAscending => _compareCalendarDates(
        first.plannedDate,
        second.plannedDate,
      ),
      GoalTaskSort.dueDateAscending => _compareCalendarDates(
        first.dueDate,
        second.dueDate,
      ),
    };
    return comparison != 0 ? comparison : first.id.compareTo(second.id);
  });
  return sorted;
}

int _compareCalendarDates(DateTime? first, DateTime? second) {
  if (first == null && second == null) return 0;
  if (first == null) return 1;
  if (second == null) return -1;
  return _dateOnly(first).compareTo(_dateOnly(second));
}
