import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/progress/data/progress_providers.dart';
import 'package:momentum/features/progress/domain/progress_analytics_repository.dart';
import 'package:momentum/features/progress/domain/progress_period.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

void main() {
  test(
    'selected period changes date range and refreshes only range query',
    () async {
      final _FakeProgressAnalyticsRepository repository =
          _FakeProgressAnalyticsRepository();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          progressAnalyticsRepositoryProvider.overrideWithValue(repository),
          progressLocalDateProvider.overrideWith(_FixedLocalDateController.new),
        ],
      );
      addTearDown(container.dispose);

      final ProviderSubscription<AsyncValue<List<TaskHistoryEvent>>>
      completionSubscription = container.listen(
        progressCompletionEventsProvider,
        (_, _) {},
        fireImmediately: true,
      );
      final ProviderSubscription<AsyncValue<int>> pendingSubscription =
          container.listen(
            progressPendingTaskCountProvider,
            (_, _) {},
            fireImmediately: true,
          );
      addTearDown(completionSubscription.close);
      addTearDown(pendingSubscription.close);

      await Future<void>.delayed(Duration.zero);
      expect(container.read(progressPeriodProvider), ProgressPeriod.sevenDays);
      expect(
        container.read(progressDateRangeProvider).startLocal,
        DateTime(2026, 12, 16),
      );
      expect(repository.completionPeriods, <ProgressPeriod>[
        ProgressPeriod.sevenDays,
      ]);
      expect(repository.pendingQueryCount, 1);

      container
          .read(progressPeriodProvider.notifier)
          .select(ProgressPeriod.thirtyDays);
      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(progressDateRangeProvider).startLocal,
        DateTime(2026, 11, 23),
      );
      expect(repository.completionPeriods, <ProgressPeriod>[
        ProgressPeriod.sevenDays,
        ProgressPeriod.thirtyDays,
      ]);
      expect(repository.pendingQueryCount, 1);
    },
  );
}

class _FixedLocalDateController extends ProgressLocalDateController {
  @override
  DateTime build() => DateTime(2026, 12, 22);
}

class _FakeProgressAnalyticsRepository implements ProgressAnalyticsRepository {
  final List<ProgressPeriod> completionPeriods = <ProgressPeriod>[];
  int pendingQueryCount = 0;

  @override
  Stream<List<TaskHistoryEvent>> watchCompletions(ProgressDateRange range) {
    completionPeriods.add(range.period);
    return Stream<List<TaskHistoryEvent>>.value(const []);
  }

  @override
  Stream<int> watchPendingTaskCount() {
    pendingQueryCount++;
    return Stream<int>.value(0);
  }

  @override
  Stream<int> watchCurrentStreak({required DateTime now}) =>
      Stream<int>.value(0);

  @override
  Stream<List<TaskHistoryEntry>> watchRecentActivity({required int limit}) =>
      Stream<List<TaskHistoryEntry>>.value(const []);
}
