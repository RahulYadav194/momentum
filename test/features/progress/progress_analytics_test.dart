import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/goals/domain/goal_progress.dart';
import 'package:momentum/features/progress/domain/progress_analytics.dart';
import 'package:momentum/features/progress/domain/progress_period.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 22, 15);

  TaskHistoryEvent event(
    String id,
    String taskId,
    TaskHistoryEventType type,
    DateTime occurredAt,
  ) {
    return TaskHistoryEvent(
      id: id,
      taskId: taskId,
      eventType: type,
      occurredAt: occurredAt,
    );
  }

  test('range covers selected local dates and converts midnight to UTC', () {
    final ProgressDateRange range = ProgressDateRange.forPeriod(
      period: ProgressPeriod.sevenDays,
      now: now,
    );

    expect(range.startLocal, DateTime(2026, 12, 16));
    expect(range.endLocalExclusive, DateTime(2026, 12, 23));
    expect(range.startUtc, range.startLocal.toUtc());
    expect(range.endUtcExclusive, range.endLocalExclusive.toUtc());
  });

  test('re-completion counts as an event but only one completed task', () {
    final ProgressDateRange range = ProgressDateRange.forPeriod(
      period: ProgressPeriod.sevenDays,
      now: now,
    );
    final DateTime firstDay = range.startLocal;
    final ProgressAnalyticsData data = ProgressAnalyticsData.fromEvents(
      dateRange: range,
      completionEvents: <TaskHistoryEvent>[
        event('first', 'task-a', TaskHistoryEventType.completed, firstDay),
        event(
          'reopened',
          'task-a',
          TaskHistoryEventType.reopened,
          firstDay.add(const Duration(hours: 1)),
        ),
        event(
          'second',
          'task-a',
          TaskHistoryEventType.completed,
          firstDay.add(const Duration(hours: 2)),
        ),
        event(
          'third',
          'task-b',
          TaskHistoryEventType.completed,
          firstDay.add(const Duration(days: 1)),
        ),
      ],
      pendingTaskCount: 3,
      currentStreak: 2,
      recentActivity: const [],
      activeGoals: const [],
    );

    expect(data.uniqueCompletedTaskCount, 2);
    expect(data.dailyActivity.first.completions, 2);
    expect(data.dailyActivity[1].completions, 1);
    expect(data.activeDayCount, 2);
    expect(data.pendingTaskCount, 3);
    expect(data.currentStreak, 2);
  });

  test('empty activity returns a zero-filled selected period', () {
    final ProgressDateRange range = ProgressDateRange.forPeriod(
      period: ProgressPeriod.thirtyDays,
      now: now,
    );
    final ProgressAnalyticsData data = ProgressAnalyticsData.fromEvents(
      dateRange: range,
      completionEvents: const [],
      pendingTaskCount: 0,
      currentStreak: 0,
      recentActivity: const [],
      activeGoals: const [],
    );

    expect(data.dailyActivity, hasLength(30));
    expect(
      data.dailyActivity.every((ProgressDailyActivity day) {
        return day.completions == 0;
      }),
      isTrue,
    );
    expect(data.uniqueCompletedTaskCount, 0);
    expect(data.activeDayCount, 0);
  });

  test('analytics ignore events outside range and non-completion events', () {
    final ProgressDateRange range = ProgressDateRange.forPeriod(
      period: ProgressPeriod.sevenDays,
      now: now,
    );
    final ProgressAnalyticsData data = ProgressAnalyticsData.fromEvents(
      dateRange: range,
      completionEvents: <TaskHistoryEvent>[
        event(
          'before',
          'task-before',
          TaskHistoryEventType.completed,
          range.startLocal.subtract(const Duration(seconds: 1)),
        ),
        event(
          'created',
          'task-created',
          TaskHistoryEventType.created,
          range.startLocal,
        ),
        event(
          'after',
          'task-after',
          TaskHistoryEventType.completed,
          range.endLocalExclusive,
        ),
      ],
      pendingTaskCount: 0,
      currentStreak: 0,
      recentActivity: const [],
      activeGoals: const [],
    );

    expect(data.uniqueCompletedTaskCount, 0);
    expect(data.activeDayCount, 0);
  });

  test(
    'current streak is preserved through today when yesterday was active',
    () {
      final DateTime today = DateTime(now.year, now.month, now.day);
      final List<DateTime> completions = List<DateTime>.generate(
        4,
        (int index) =>
            DateTime(today.year, today.month, today.day - index - 1, 12),
      );

      expect(
        calculateCurrentStreak(completionEvents: completions, now: now),
        4,
      );
    },
  );

  test('current streak stops at an inactive day', () {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final List<DateTime> completions = <DateTime>[
      today.add(const Duration(hours: 9)),
      DateTime(today.year, today.month, today.day - 2, 12),
      DateTime(today.year, today.month, today.day - 3, 12),
    ];

    expect(calculateCurrentStreak(completionEvents: completions, now: now), 1);
  });

  test('current streak is zero after more than one inactive day', () {
    final DateTime today = DateTime(now.year, now.month, now.day);

    expect(
      calculateCurrentStreak(
        completionEvents: <DateTime>[
          DateTime(today.year, today.month, today.day - 2, 12),
        ],
        now: now,
      ),
      0,
    );
  });

  test('active goal summaries reuse GoalProgress and exclude other goals', () {
    Goal makeGoal(
      String id, {
      GoalStatus status = GoalStatus.active,
      DateTime? archivedAt,
    }) {
      return Goal(
        id: id,
        title: id,
        status: status,
        createdAt: now,
        updatedAt: now,
        archivedAt: archivedAt,
      );
    }

    Task makeTask(
      String id, {
      required String goalId,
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
        createdAt: now,
        updatedAt: now,
        archivedAt: archivedAt,
        deletedAt: deletedAt,
      );
    }

    final List<ProgressGoalSummary> summaries = buildActiveGoalSummaries(
      goals: <Goal>[
        makeGoal('active'),
        makeGoal('completed', status: GoalStatus.completed),
        makeGoal('archived', archivedAt: now),
      ],
      tasks: <Task>[
        makeTask('pending', goalId: 'active'),
        makeTask(
          'completed-task',
          goalId: 'active',
          status: TaskStatus.completed,
        ),
        makeTask('archived-task', goalId: 'active', archivedAt: now),
        makeTask('deleted-task', goalId: 'active', deletedAt: now),
      ],
    );

    expect(summaries, hasLength(1));
    expect(summaries.single.goal.id, 'active');
    expect(summaries.single.progress, isA<GoalProgress>());
    expect(summaries.single.progress.pendingTasks, 1);
    expect(summaries.single.progress.completedTasks, 1);
    expect(summaries.single.progress.completionRatio, 0.5);

    final ProgressAnalyticsData data = ProgressAnalyticsData.fromEvents(
      dateRange: ProgressDateRange.forPeriod(
        period: ProgressPeriod.sevenDays,
        now: now,
      ),
      completionEvents: const [],
      pendingTaskCount: 0,
      currentStreak: 0,
      recentActivity: const [],
      activeGoals: summaries,
    );
    expect(data.overallGoalProgress.pendingTasks, 1);
    expect(data.overallGoalProgress.completedTasks, 1);
    expect(data.overallGoalProgress.completionRatio, 0.5);
  });
}
