import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/features/goals/data/goal_providers.dart';
import 'package:momentum/features/progress/data/progress_providers.dart';
import 'package:momentum/features/progress/domain/progress_analytics.dart';
import 'package:momentum/features/progress/presentation/progress_activity_chart.dart';
import 'package:momentum/features/progress/presentation/progress_dashboard_sections.dart';
import 'package:momentum/features/progress/presentation/progress_period_selector.dart';
import 'package:momentum/features/tasks/data/task_providers.dart';
import 'package:momentum/shared/widgets/async_state.dart';

/// The dashboard summarising the user's productivity and goal progress.
class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<ProgressAnalyticsData> analyticsAsync = ref.watch(
      progressAnalyticsDataProvider,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: <Widget>[
                Text(
                  'Your overview',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Your productivity at a glance.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                const ProgressPeriodSelector(),
                const SizedBox(height: 20),
                analyticsAsync.when(
                  loading: () => const AsyncLoadingState(
                    message: 'Loading progress analytics',
                  ),
                  error: (Object error, StackTrace stackTrace) =>
                      AsyncErrorState(
                        message: 'Could not load progress. Please try again.',
                        retryLabel: 'Retry progress',
                        onRetry: () => _retryAnalytics(ref),
                      ),
                  data: (ProgressAnalyticsData data) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ProgressOverviewSection(data: data),
                      const SizedBox(height: 20),
                      ProgressActivityChart(dailyActivity: data.dailyActivity),
                      const SizedBox(height: 20),
                      ProgressConsistencySection(data: data),
                      const SizedBox(height: 20),
                      ProgressGoalsSection(data: data),
                      const SizedBox(height: 12),
                      ProgressRecentActivitySection(
                        entries: data.recentActivity,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _retryAnalytics(WidgetRef ref) {
    ref.invalidate(progressAnalyticsDataProvider);
    ref.invalidate(progressCompletionEventsProvider);
    ref.invalidate(progressPendingTaskCountProvider);
    ref.invalidate(progressCurrentStreakProvider);
    ref.invalidate(progressRecentActivityProvider);
    ref.invalidate(progressActiveGoalSummariesProvider);
    ref.invalidate(goalListProvider);
    ref.invalidate(taskListProvider);
  }
}
