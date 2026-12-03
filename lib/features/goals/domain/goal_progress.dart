import '../../tasks/domain/task.dart';

/// A factual completion summary derived from tasks currently associated with a
/// Goal. Archived and soft-deleted task records are excluded.
class GoalProgress {
  const GoalProgress({
    required this.pendingTasks,
    required this.completedTasks,
  });

  factory GoalProgress.fromTasks({
    required String goalId,
    required Iterable<Task> tasks,
  }) {
    final Set<String> countedTaskIds = <String>{};
    int pendingTasks = 0;
    int completedTasks = 0;

    for (final Task task in tasks) {
      if (task.goalId != goalId ||
          task.archivedAt != null ||
          task.deletedAt != null ||
          !countedTaskIds.add(task.id)) {
        continue;
      }

      switch (task.status) {
        case TaskStatus.pending:
          pendingTasks++;
        case TaskStatus.completed:
          completedTasks++;
      }
    }

    return GoalProgress(
      pendingTasks: pendingTasks,
      completedTasks: completedTasks,
    );
  }

  final int pendingTasks;
  final int completedTasks;

  int get totalTasks => pendingTasks + completedTasks;

  /// The completed-task ratio, or null when there are no eligible tasks.
  double? get completionRatio =>
      totalTasks == 0 ? null : completedTasks / totalTasks;

  bool get isEmpty => totalTasks == 0;
}
