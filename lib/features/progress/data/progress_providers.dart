import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/core/database/app_database.dart'
    hide Goal, Task, TaskHistoryEvent;
import 'package:momentum/features/goals/data/goal_providers.dart';
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/progress/data/drift_progress_analytics_repository.dart';
import 'package:momentum/features/progress/domain/progress_analytics.dart';
import 'package:momentum/features/progress/domain/progress_analytics_repository.dart';
import 'package:momentum/features/progress/domain/progress_period.dart';
import 'package:momentum/features/tasks/data/task_providers.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

const int progressRecentActivityLimit = 10;

final Provider<ProgressAnalyticsRepository>
progressAnalyticsRepositoryProvider = Provider<ProgressAnalyticsRepository>((
  Ref ref,
) {
  final AppDatabase database = ref.watch(appDatabaseProvider);
  return DriftProgressAnalyticsRepository(database);
});

final NotifierProvider<ProgressPeriodController, ProgressPeriod>
progressPeriodProvider =
    NotifierProvider<ProgressPeriodController, ProgressPeriod>(
      ProgressPeriodController.new,
    );

class ProgressPeriodController extends Notifier<ProgressPeriod> {
  @override
  ProgressPeriod build() => ProgressPeriod.sevenDays;

  void select(ProgressPeriod period) {
    state = period;
  }
}

final NotifierProvider<ProgressLocalDateController, DateTime>
progressLocalDateProvider =
    NotifierProvider<ProgressLocalDateController, DateTime>(
      ProgressLocalDateController.new,
    );

class ProgressLocalDateController extends Notifier<DateTime> {
  Timer? _midnightTimer;

  @override
  DateTime build() {
    ref.onDispose(() => _midnightTimer?.cancel());
    _scheduleNextLocalMidnight();
    return _localDateOnly(DateTime.now());
  }

  void _scheduleNextLocalMidnight() {
    _midnightTimer?.cancel();
    final DateTime now = DateTime.now();
    final DateTime nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(nextMidnight.difference(now), () {
      state = _localDateOnly(DateTime.now());
      _scheduleNextLocalMidnight();
    });
  }

  DateTime _localDateOnly(DateTime value) {
    final DateTime local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}

final Provider<ProgressDateRange> progressDateRangeProvider =
    Provider<ProgressDateRange>((Ref ref) {
      return ProgressDateRange.forPeriod(
        period: ref.watch(progressPeriodProvider),
        now: ref.watch(progressLocalDateProvider),
      );
    });

final StreamProvider<List<TaskHistoryEvent>> progressCompletionEventsProvider =
    StreamProvider<List<TaskHistoryEvent>>((Ref ref) {
      final ProgressAnalyticsRepository repository = ref.watch(
        progressAnalyticsRepositoryProvider,
      );
      return repository.watchCompletions(ref.watch(progressDateRangeProvider));
    });

final StreamProvider<int> progressPendingTaskCountProvider =
    StreamProvider<int>((Ref ref) {
      final ProgressAnalyticsRepository repository = ref.watch(
        progressAnalyticsRepositoryProvider,
      );
      return repository.watchPendingTaskCount();
    });

final StreamProvider<int> progressCurrentStreakProvider = StreamProvider<int>((
  Ref ref,
) {
  final ProgressAnalyticsRepository repository = ref.watch(
    progressAnalyticsRepositoryProvider,
  );
  return repository.watchCurrentStreak(
    now: ref.watch(progressLocalDateProvider),
  );
});

final StreamProvider<List<TaskHistoryEntry>> progressRecentActivityProvider =
    StreamProvider<List<TaskHistoryEntry>>((Ref ref) {
      final ProgressAnalyticsRepository repository = ref.watch(
        progressAnalyticsRepositoryProvider,
      );
      return repository.watchRecentActivity(limit: progressRecentActivityLimit);
    });

final Provider<AsyncValue<List<ProgressGoalSummary>>>
progressActiveGoalSummariesProvider =
    Provider<AsyncValue<List<ProgressGoalSummary>>>((Ref ref) {
      final AsyncValue<List<Goal>> goalsAsync = ref.watch(goalListProvider);
      final AsyncValue<List<Task>> tasksAsync = ref.watch(taskListProvider);

      if (goalsAsync.hasError) {
        return AsyncError<List<ProgressGoalSummary>>(
          goalsAsync.error!,
          goalsAsync.stackTrace!,
        );
      }
      if (tasksAsync.hasError) {
        return AsyncError<List<ProgressGoalSummary>>(
          tasksAsync.error!,
          tasksAsync.stackTrace!,
        );
      }
      if (goalsAsync.isLoading ||
          !goalsAsync.hasValue ||
          tasksAsync.isLoading ||
          !tasksAsync.hasValue) {
        return const AsyncLoading<List<ProgressGoalSummary>>();
      }

      return AsyncData<List<ProgressGoalSummary>>(
        buildActiveGoalSummaries(
          goals: goalsAsync.value!,
          tasks: tasksAsync.value!,
        ),
      );
    });

final Provider<AsyncValue<ProgressAnalyticsData>>
progressAnalyticsDataProvider = Provider<AsyncValue<ProgressAnalyticsData>>((
  Ref ref,
) {
  final AsyncValue<List<TaskHistoryEvent>> completionsAsync = ref.watch(
    progressCompletionEventsProvider,
  );
  final AsyncValue<int> pendingAsync = ref.watch(
    progressPendingTaskCountProvider,
  );
  final AsyncValue<int> streakAsync = ref.watch(progressCurrentStreakProvider);
  final AsyncValue<List<TaskHistoryEntry>> recentAsync = ref.watch(
    progressRecentActivityProvider,
  );
  final AsyncValue<List<ProgressGoalSummary>> goalsAsync = ref.watch(
    progressActiveGoalSummariesProvider,
  );

  if (completionsAsync.hasError) {
    return AsyncError<ProgressAnalyticsData>(
      completionsAsync.error!,
      completionsAsync.stackTrace!,
    );
  }
  if (pendingAsync.hasError) {
    return AsyncError<ProgressAnalyticsData>(
      pendingAsync.error!,
      pendingAsync.stackTrace!,
    );
  }
  if (streakAsync.hasError) {
    return AsyncError<ProgressAnalyticsData>(
      streakAsync.error!,
      streakAsync.stackTrace!,
    );
  }
  if (recentAsync.hasError) {
    return AsyncError<ProgressAnalyticsData>(
      recentAsync.error!,
      recentAsync.stackTrace!,
    );
  }
  if (goalsAsync.hasError) {
    return AsyncError<ProgressAnalyticsData>(
      goalsAsync.error!,
      goalsAsync.stackTrace!,
    );
  }
  if (completionsAsync.isLoading ||
      !completionsAsync.hasValue ||
      pendingAsync.isLoading ||
      !pendingAsync.hasValue ||
      streakAsync.isLoading ||
      !streakAsync.hasValue ||
      recentAsync.isLoading ||
      !recentAsync.hasValue ||
      goalsAsync.isLoading ||
      !goalsAsync.hasValue) {
    return const AsyncLoading<ProgressAnalyticsData>();
  }

  return AsyncData<ProgressAnalyticsData>(
    ProgressAnalyticsData.fromEvents(
      dateRange: ref.watch(progressDateRangeProvider),
      completionEvents: completionsAsync.value!,
      pendingTaskCount: pendingAsync.value!,
      currentStreak: streakAsync.value!,
      recentActivity: recentAsync.value!,
      activeGoals: goalsAsync.value!,
    ),
  );
});
