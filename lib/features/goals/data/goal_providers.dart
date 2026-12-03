import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/core/database/app_database.dart'
    hide Goal, GoalHistoryEvent, Task;
import 'package:momentum/features/goals/data/drift_goal_repository.dart';
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/goals/domain/goal_history_event.dart';
import 'package:momentum/features/goals/domain/goal_progress.dart';
import 'package:momentum/features/goals/domain/goal_repository.dart';
import 'package:momentum/features/tasks/data/task_providers.dart';
import 'package:momentum/features/tasks/domain/task.dart';

/// Provides the Goal repository using the shared application database.
final Provider<GoalRepository> goalRepositoryProvider =
    Provider<GoalRepository>((Ref ref) {
      final AppDatabase database = ref.watch(appDatabaseProvider);
      return DriftGoalRepository(database);
    });

/// A reactive stream of all Goals, including completed and archived Goals.
final StreamProvider<List<Goal>> goalListProvider = StreamProvider<List<Goal>>((
  Ref ref,
) {
  final GoalRepository repository = ref.watch(goalRepositoryProvider);
  return repository.watchAll();
});

/// Progress derived from the active task stream; no progress is persisted.
final goalProgressProvider = Provider.family<AsyncValue<GoalProgress>, String>((
  Ref ref,
  String goalId,
) {
  final AsyncValue<List<Task>> tasksAsync = ref.watch(taskListProvider);
  return tasksAsync.whenData(
    (List<Task> tasks) => GoalProgress.fromTasks(goalId: goalId, tasks: tasks),
  );
});

/// A reactive stream of one Goal's current state.
final goalByIdProvider = StreamProvider.family<Goal?, String>((
  Ref ref,
  String id,
) {
  final GoalRepository repository = ref.watch(goalRepositoryProvider);
  return repository.watchById(id);
});

/// A reactive stream of lifecycle events for one Goal.
final goalHistoryProvider =
    StreamProvider.family<List<GoalHistoryEvent>, String>((Ref ref, String id) {
      final GoalRepository repository = ref.watch(goalRepositoryProvider);
      return repository.watchHistoryForGoal(id);
    });
