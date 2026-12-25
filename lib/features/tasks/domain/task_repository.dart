import 'dart:async';

import 'task.dart';
import 'task_history_entry.dart';
import 'task_history_event.dart';

class TaskPersistenceException implements Exception {
  const TaskPersistenceException();

  @override
  String toString() => 'The task could not be saved.';
}

/// Contract for task persistence.
abstract class TaskRepository {
  Future<Task> create(TaskDraft draft);
  Future<Task?> getById(String id);
  Future<List<Task>> getAll();
  Future<List<Task>> getTasksForGoal(String goalId);
  Stream<List<Task>> watchAll();
  Stream<List<Task>> watchTasksForGoal(String goalId);
  Stream<Task?> watchById(String id);
  Future<Task> update(String id, TaskUpdate update);
  Future<bool> delete(String id);
  Future<Task> archive(String id);
  Future<Task> complete(String id);
  Future<Task> reopen(String id);
  Future<List<TaskHistoryEvent>> getHistoryForTask(String id);
  Future<List<TaskHistoryEvent>> getAllHistory();
  Future<int> countCompletedTasksBetween({
    required DateTime startInclusive,
    required DateTime endExclusive,
  });
  Stream<List<TaskHistoryEvent>> watchAllHistory();
  Stream<List<TaskHistoryEntry>> watchAllHistoryWithTaskTitles();
}
