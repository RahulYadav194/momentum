import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/goals/domain/goal_progress.dart';
import 'package:momentum/features/tasks/domain/task.dart';

void main() {
  final DateTime now = DateTime(2026, 11, 30);

  Task task(
    String id, {
    String? goalId = 'goal-a',
    TaskStatus status = TaskStatus.pending,
    DateTime? archivedAt,
    DateTime? deletedAt,
  }) {
    return Task(
      id: id,
      title: id,
      status: status,
      priority: TaskPriority.medium,
      goalId: goalId,
      archivedAt: archivedAt,
      deletedAt: deletedAt,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('an empty Goal has no percentage-like progress value', () {
    final GoalProgress progress = GoalProgress.fromTasks(
      goalId: 'goal-a',
      tasks: const <Task>[],
    );

    expect(progress.pendingTasks, 0);
    expect(progress.completedTasks, 0);
    expect(progress.totalTasks, 0);
    expect(progress.completionRatio, isNull);
    expect(progress.isEmpty, isTrue);
  });

  test('does not count a task without a Goal assignment', () {
    final GoalProgress progress = GoalProgress.fromTasks(
      goalId: 'goal-a',
      tasks: <Task>[task('unassigned', goalId: null)],
    );

    expect(progress.pendingTasks, 0);
    expect(progress.completedTasks, 0);
    expect(progress.totalTasks, 0);
    expect(progress.completionRatio, isNull);
  });

  test('counts only pending tasks for a Goal', () {
    final GoalProgress progress = GoalProgress.fromTasks(
      goalId: 'goal-a',
      tasks: <Task>[task('one'), task('two')],
    );

    expect(progress.pendingTasks, 2);
    expect(progress.completedTasks, 0);
    expect(progress.completionRatio, 0);
  });

  test('counts only completed tasks as complete', () {
    final GoalProgress progress = GoalProgress.fromTasks(
      goalId: 'goal-a',
      tasks: <Task>[
        task('one', status: TaskStatus.completed),
        task('two', status: TaskStatus.completed),
      ],
    );

    expect(progress.pendingTasks, 0);
    expect(progress.completedTasks, 2);
    expect(progress.completionRatio, 1);
  });

  test('calculates a mixed completion ratio', () {
    final GoalProgress progress = GoalProgress.fromTasks(
      goalId: 'goal-a',
      tasks: <Task>[
        task('pending'),
        task('completed', status: TaskStatus.completed),
        task('also-pending'),
      ],
    );

    expect(progress.pendingTasks, 2);
    expect(progress.completedTasks, 1);
    expect(progress.totalTasks, 3);
    expect(progress.completionRatio, closeTo(1 / 3, 0.0001));
  });

  test('excludes retained tasks and tasks associated with other Goals', () {
    final GoalProgress progress = GoalProgress.fromTasks(
      goalId: 'goal-a',
      tasks: <Task>[
        task('active'),
        task('archived', archivedAt: now),
        task('deleted', deletedAt: now),
        task('other-goal', goalId: 'goal-b'),
        task('active', status: TaskStatus.completed),
      ],
    );

    expect(progress.pendingTasks, 1);
    expect(progress.completedTasks, 0);
    expect(progress.totalTasks, 1);
  });
}
