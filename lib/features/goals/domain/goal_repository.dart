import 'dart:async';

import 'goal.dart';
import 'goal_history_event.dart';

/// Contract for goal persistence and lifecycle operations.
abstract class GoalRepository {
  Future<Goal> create(GoalDraft draft);
  Future<Goal?> getById(String id);
  Future<List<Goal>> getAll();
  Stream<List<Goal>> watchAll();
  Stream<Goal?> watchById(String id);
  Future<Goal> update(String id, GoalUpdate update);
  Future<Goal> complete(String id);
  Future<Goal> reopen(String id);
  Future<Goal> archive(String id);
  Future<Goal> restore(String id);
  Future<List<GoalHistoryEvent>> getHistoryForGoal(String id);
  Stream<List<GoalHistoryEvent>> watchHistoryForGoal(String id);
}
