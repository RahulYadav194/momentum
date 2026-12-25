import '../../tasks/domain/task.dart';

/// Aggregate-only task context used to select reminder notification content.
class ReminderTaskContextSummary {
  const ReminderTaskContextSummary({
    required this.plannedTodayTaskCount,
    required this.eligiblePendingTaskCount,
    required this.overduePendingTaskCount,
    required this.eligibleHighPriorityTaskCount,
    required this.completedTodayTaskCount,
  }) : assert(plannedTodayTaskCount >= 0),
       assert(eligiblePendingTaskCount >= 0),
       assert(overduePendingTaskCount >= 0),
       assert(eligibleHighPriorityTaskCount >= 0),
       assert(completedTodayTaskCount == null || completedTodayTaskCount >= 0);

  factory ReminderTaskContextSummary.fromTasks({
    required List<Task> tasks,
    required DateTime localNow,
    int? completedTodayTaskCount,
  }) {
    int plannedTodayTaskCount = 0;
    int eligiblePendingTaskCount = 0;
    int overduePendingTaskCount = 0;
    int eligibleHighPriorityTaskCount = 0;

    for (final Task task in tasks) {
      if (task.isArchived || task.deletedAt != null) continue;
      if (task.status != TaskStatus.pending) continue;

      final DateTime? plannedDate = task.plannedDate;
      final bool eligible = isEligiblePendingTask(task, localNow);
      if (eligible) {
        eligiblePendingTaskCount++;
        if (task.priority == TaskPriority.high) {
          eligibleHighPriorityTaskCount++;
        }
      }
      if (plannedDate != null && isSameLocalDate(plannedDate, localNow)) {
        plannedTodayTaskCount++;
      }

      final DateTime? dueDate = task.dueDate;
      if (dueDate != null && isBeforeLocalDate(dueDate, localNow)) {
        overduePendingTaskCount++;
      }
    }

    return ReminderTaskContextSummary(
      plannedTodayTaskCount: plannedTodayTaskCount,
      eligiblePendingTaskCount: eligiblePendingTaskCount,
      overduePendingTaskCount: overduePendingTaskCount,
      eligibleHighPriorityTaskCount: eligibleHighPriorityTaskCount,
      completedTodayTaskCount: completedTodayTaskCount,
    );
  }

  /// Active pending tasks planned for the current local calendar date.
  final int plannedTodayTaskCount;

  /// Pending tasks eligible under the reminder decision's planned-date rule.
  final int eligiblePendingTaskCount;

  /// Pending tasks whose date-only due date precedes the current local date.
  final int overduePendingTaskCount;

  /// Eligible pending tasks with high priority.
  final int eligibleHighPriorityTaskCount;

  /// Distinct tasks completed today that remain completed; null means the
  /// completion history was unavailable, not that nothing was done.
  final int? completedTodayTaskCount;

  static bool isEligiblePendingTask(Task task, DateTime localNow) {
    if (task.status != TaskStatus.pending) return false;
    final DateTime? plannedDate = task.plannedDate;
    return plannedDate == null || !isAfterLocalDate(plannedDate, localNow);
  }

  static bool isSameLocalDate(DateTime first, DateTime second) {
    final DateTime localFirst = first.toLocal();
    final DateTime localSecond = second.toLocal();
    return localFirst.year == localSecond.year &&
        localFirst.month == localSecond.month &&
        localFirst.day == localSecond.day;
  }

  static bool isBeforeLocalDate(DateTime first, DateTime second) {
    final DateTime localFirst = first.toLocal();
    final DateTime localSecond = second.toLocal();
    if (localFirst.year != localSecond.year) {
      return localFirst.year < localSecond.year;
    }
    if (localFirst.month != localSecond.month) {
      return localFirst.month < localSecond.month;
    }
    return localFirst.day < localSecond.day;
  }

  static bool isAfterLocalDate(DateTime first, DateTime second) {
    final DateTime localFirst = first.toLocal();
    final DateTime localSecond = second.toLocal();
    if (localFirst.year != localSecond.year) {
      return localFirst.year > localSecond.year;
    }
    if (localFirst.month != localSecond.month) {
      return localFirst.month > localSecond.month;
    }
    return localFirst.day > localSecond.day;
  }
}
