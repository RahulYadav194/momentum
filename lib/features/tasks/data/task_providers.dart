import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:momentum/core/database/app_database.dart' hide Task;
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_repository.dart';

/// Provides the task repository to the widget tree.
///
/// Reuses [appDatabaseProvider] so the database lifecycle is managed in one
/// place. The repository is created lazily and shares the database instance.
final Provider<TaskRepository> taskRepositoryProvider =
    Provider<TaskRepository>((Ref ref) {
      final AppDatabase database = ref.watch(appDatabaseProvider);
      return DriftTaskRepository(database);
    });

/// A reactive stream of active tasks, ordered newest first.
final StreamProvider<List<Task>> taskListProvider = StreamProvider<List<Task>>((
  Ref ref,
) {
  final TaskRepository repository = ref.watch(taskRepositoryProvider);
  return repository.watchAll();
});

/// A reactive stream of all retained tasks associated with one Goal.
final tasksForGoalProvider = StreamProvider.family<List<Task>, String>((
  Ref ref,
  String goalId,
) {
  final TaskRepository repository = ref.watch(taskRepositoryProvider);
  return repository.watchTasksForGoal(goalId);
});

/// A reactive task-history projection using each task's current title.
final StreamProvider<List<TaskHistoryEntry>> taskHistoryEntriesProvider =
    StreamProvider<List<TaskHistoryEntry>>((Ref ref) {
      final TaskRepository repository = ref.watch(taskRepositoryProvider);
      return repository.watchAllHistoryWithTaskTitles();
    });
