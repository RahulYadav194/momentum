import '../../tasks/domain/task_history_entry.dart';
import '../../tasks/domain/task_history_event.dart';
import 'progress_period.dart';

abstract interface class ProgressAnalyticsRepository {
  Stream<List<TaskHistoryEvent>> watchCompletions(ProgressDateRange range);

  Stream<int> watchPendingTaskCount();

  Stream<int> watchCurrentStreak({required DateTime now});

  Stream<List<TaskHistoryEntry>> watchRecentActivity({required int limit});
}
