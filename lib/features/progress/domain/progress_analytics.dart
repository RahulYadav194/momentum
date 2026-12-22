import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/goals/domain/goal_progress.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

import 'progress_period.dart';

class ProgressDailyActivity {
  const ProgressDailyActivity({required this.date, required this.completions});

  final DateTime date;
  final int completions;
}

class ProgressGoalSummary {
  const ProgressGoalSummary({required this.goal, required this.progress});

  final Goal goal;
  final GoalProgress progress;
}

class ProgressAnalyticsData {
  const ProgressAnalyticsData({
    required this.dateRange,
    required this.dailyActivity,
    required this.uniqueCompletedTaskCount,
    required this.pendingTaskCount,
    required this.activeDayCount,
    required this.currentStreak,
    required this.recentActivity,
    required this.activeGoals,
  });

  factory ProgressAnalyticsData.fromEvents({
    required ProgressDateRange dateRange,
    required Iterable<TaskHistoryEvent> completionEvents,
    required int pendingTaskCount,
    required int currentStreak,
    required Iterable<TaskHistoryEntry> recentActivity,
    required Iterable<ProgressGoalSummary> activeGoals,
  }) {
    if (pendingTaskCount < 0) {
      throw ArgumentError.value(pendingTaskCount, 'pendingTaskCount');
    }
    if (currentStreak < 0) {
      throw ArgumentError.value(currentStreak, 'currentStreak');
    }

    final Map<DateTime, int> completionsByDate = <DateTime, int>{};
    final Set<String> completedTaskIds = <String>{};
    for (final TaskHistoryEvent event in completionEvents) {
      if (event.eventType != TaskHistoryEventType.completed) continue;

      final DateTime localTime = event.occurredAt.toLocal();
      if (localTime.isBefore(dateRange.startLocal) ||
          !localTime.isBefore(dateRange.endLocalExclusive)) {
        continue;
      }

      final DateTime localDate = DateTime(
        localTime.year,
        localTime.month,
        localTime.day,
      );
      completionsByDate.update(
        localDate,
        (int count) => count + 1,
        ifAbsent: () => 1,
      );
      completedTaskIds.add(event.taskId);
    }

    final List<ProgressDailyActivity> dailyActivity = <ProgressDailyActivity>[];
    DateTime date = dateRange.startLocal;
    while (date.isBefore(dateRange.endLocalExclusive)) {
      dailyActivity.add(
        ProgressDailyActivity(
          date: date,
          completions: completionsByDate[date] ?? 0,
        ),
      );
      date = DateTime(date.year, date.month, date.day + 1);
    }

    return ProgressAnalyticsData(
      dateRange: dateRange,
      dailyActivity: List<ProgressDailyActivity>.unmodifiable(dailyActivity),
      uniqueCompletedTaskCount: completedTaskIds.length,
      pendingTaskCount: pendingTaskCount,
      activeDayCount: completionsByDate.length,
      currentStreak: currentStreak,
      recentActivity: List<TaskHistoryEntry>.unmodifiable(recentActivity),
      activeGoals: List<ProgressGoalSummary>.unmodifiable(activeGoals),
    );
  }

  final ProgressDateRange dateRange;
  final List<ProgressDailyActivity> dailyActivity;
  final int uniqueCompletedTaskCount;
  final int pendingTaskCount;
  final int activeDayCount;
  final int currentStreak;
  final List<TaskHistoryEntry> recentActivity;
  final List<ProgressGoalSummary> activeGoals;

  GoalProgress get overallGoalProgress => GoalProgress(
    pendingTasks: activeGoals.fold<int>(
      0,
      (int total, ProgressGoalSummary summary) =>
          total + summary.progress.pendingTasks,
    ),
    completedTasks: activeGoals.fold<int>(
      0,
      (int total, ProgressGoalSummary summary) =>
          total + summary.progress.completedTasks,
    ),
  );
}

List<ProgressGoalSummary> buildActiveGoalSummaries({
  required Iterable<Goal> goals,
  required Iterable<Task> tasks,
}) {
  final List<Task> taskList = tasks.toList(growable: false);
  return List<ProgressGoalSummary>.unmodifiable(
    goals
        .where((Goal goal) => goal.isActive)
        .map(
          (Goal goal) => ProgressGoalSummary(
            goal: goal,
            progress: GoalProgress.fromTasks(goalId: goal.id, tasks: taskList),
          ),
        ),
  );
}

int calculateCurrentStreak({
  required Iterable<DateTime> completionEvents,
  required DateTime now,
}) {
  final Set<DateTime> activeDates = completionEvents
      .map(_localDateOnly)
      .toSet();
  final DateTime today = _localDateOnly(now);
  final DateTime yesterday = DateTime(today.year, today.month, today.day - 1);
  final DateTime anchor = activeDates.contains(today) ? today : yesterday;

  if (!activeDates.contains(anchor)) return 0;

  int streak = 0;
  DateTime date = anchor;
  while (activeDates.contains(date)) {
    streak++;
    date = DateTime(date.year, date.month, date.day - 1);
  }
  return streak;
}

DateTime _localDateOnly(DateTime value) {
  final DateTime local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}
