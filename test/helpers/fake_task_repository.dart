import 'dart:async';

import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';
import 'package:momentum/features/tasks/domain/task_repository.dart';

/// An in-memory [TaskRepository] for widget tests.
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({
    DateTime Function()? clock,
    List<Task> tasks = const <Task>[],
    List<TaskHistoryEvent> history = const <TaskHistoryEvent>[],
  }) : _clock = clock ?? DateTime.now,
       _tasks = List<Task>.of(tasks),
       _history = List<TaskHistoryEvent>.of(history);

  final DateTime Function() _clock;
  final List<Task> _tasks;
  final List<TaskHistoryEvent> _history;
  final StreamController<List<Task>> _controller =
      StreamController<List<Task>>.broadcast();
  final StreamController<List<Task>> _goalTasksController =
      StreamController<List<Task>>.broadcast();
  final StreamController<List<TaskHistoryEvent>> _historyController =
      StreamController<List<TaskHistoryEvent>>.broadcast();
  final StreamController<List<TaskHistoryEntry>> _historyProjectionController =
      StreamController<List<TaskHistoryEntry>>.broadcast();

  void replaceTasks(List<Task> tasks) {
    _tasks
      ..clear()
      ..addAll(tasks);
    _emit();
  }

  void _recordHistory(
    String taskId,
    TaskHistoryEventType eventType, {
    DateTime? previousPlannedDate,
    DateTime? newPlannedDate,
    DateTime? previousDueDate,
    DateTime? newDueDate,
    String? previousStatus,
    String? newStatus,
    String? previousGoalId,
    String? newGoalId,
  }) {
    _history.add(
      TaskHistoryEvent(
        id: 'fake-history-${_history.length}',
        taskId: taskId,
        eventType: eventType,
        occurredAt: _clock(),
        previousPlannedDate: previousPlannedDate,
        newPlannedDate: newPlannedDate,
        previousDueDate: previousDueDate,
        newDueDate: newDueDate,
        previousStatus: previousStatus,
        newStatus: newStatus,
        previousGoalId: previousGoalId,
        newGoalId: newGoalId,
      ),
    );
    _historyController.add(List<TaskHistoryEvent>.unmodifiable(_history));
    _emitHistoryProjection();
  }

  List<TaskHistoryEntry> _historyEntries() => _history
      .map((TaskHistoryEvent event) {
        String? title;
        for (final Task task in _tasks) {
          if (task.id == event.taskId) {
            title = task.title;
            break;
          }
        }
        return TaskHistoryEntry(event: event, taskTitle: title);
      })
      .toList(growable: false);

  void _emitHistoryProjection() => _historyProjectionController.add(
    List<TaskHistoryEntry>.unmodifiable(_historyEntries()),
  );

  void _emit() {
    _controller.add(
      List<Task>.unmodifiable(
        _tasks
            .where(
              (Task task) => task.deletedAt == null && task.archivedAt == null,
            )
            .toList(),
      ),
    );
    _goalTasksController.add(List<Task>.unmodifiable(_tasks));
    _emitHistoryProjection();
  }

  @override
  Future<Task> create(TaskDraft draft) async {
    final DateTime now = _clock();
    final Task task = Task(
      id: 'fake-${_tasks.length}',
      title: draft.title.trim(),
      description: draft.description?.trim(),
      status: TaskStatus.pending,
      priority: draft.priority,
      dueDate: draft.dueDate,
      plannedDate: draft.plannedDate,
      goalId: draft.goalId,
      createdAt: now,
      updatedAt: now,
    );
    _tasks.insert(0, task);
    _emit();
    _recordHistory(
      task.id,
      TaskHistoryEventType.created,
      newPlannedDate: task.plannedDate,
      newDueDate: task.dueDate,
      newStatus: task.status.name,
      newGoalId: task.goalId,
    );
    if (task.plannedDate != null) {
      _recordHistory(
        task.id,
        TaskHistoryEventType.planned,
        newPlannedDate: task.plannedDate,
      );
    }
    return task;
  }

  @override
  Future<Task?> getById(String id) async {
    for (final Task t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Future<List<Task>> getAll() async => List<Task>.unmodifiable(
    _tasks
        .where((Task task) => task.deletedAt == null && task.archivedAt == null)
        .toList(),
  );

  @override
  Future<List<Task>> getTasksForGoal(String goalId) async =>
      List<Task>.unmodifiable(
        _tasks.where((Task task) => task.goalId == goalId),
      );

  @override
  Stream<List<Task>> watchAll() {
    final StreamController<List<Task>> controller =
        StreamController<List<Task>>();
    // Emit the current state immediately, like Drift's watch().
    controller.add(
      List<Task>.unmodifiable(
        _tasks
            .where(
              (Task task) => task.deletedAt == null && task.archivedAt == null,
            )
            .toList(),
      ),
    );
    final StreamSubscription<List<Task>> subscription = _controller.stream
        .listen(controller.add);
    controller.onCancel = () => subscription.cancel();
    return controller.stream;
  }

  @override
  Stream<List<Task>> watchTasksForGoal(String goalId) {
    final StreamController<List<Task>> controller =
        StreamController<List<Task>>();
    List<Task> matchingTasks() => List<Task>.unmodifiable(
      _tasks.where((Task task) => task.goalId == goalId),
    );

    controller.add(matchingTasks());
    final StreamSubscription<List<Task>> subscription = _goalTasksController
        .stream
        .listen((_) => controller.add(matchingTasks()));
    controller.onCancel = () => subscription.cancel();
    return controller.stream;
  }

  @override
  Stream<List<TaskHistoryEntry>> watchAllHistoryWithTaskTitles() {
    final StreamController<List<TaskHistoryEntry>> controller =
        StreamController<List<TaskHistoryEntry>>();
    controller.add(List<TaskHistoryEntry>.unmodifiable(_historyEntries()));
    final StreamSubscription<List<TaskHistoryEntry>> subscription =
        _historyProjectionController.stream.listen(controller.add);
    controller.onCancel = () => subscription.cancel();
    return controller.stream;
  }

  @override
  Stream<Task?> watchById(String id) {
    final StreamController<Task?> controller = StreamController<Task?>();
    Task? findTask(List<Task> tasks) {
      for (final Task t in tasks) {
        if (t.id == id) return t;
      }
      return null;
    }

    controller.add(findTask(_tasks));
    final StreamSubscription<List<Task>> subscription = _controller.stream
        .listen((List<Task> tasks) {
          controller.add(findTask(tasks));
        });
    controller.onCancel = () => subscription.cancel();
    return controller.stream;
  }

  @override
  Stream<List<TaskHistoryEvent>> watchAllHistory() {
    final StreamController<List<TaskHistoryEvent>> controller =
        StreamController<List<TaskHistoryEvent>>();
    controller.add(List<TaskHistoryEvent>.unmodifiable(_history));
    final StreamSubscription<List<TaskHistoryEvent>> subscription =
        _historyController.stream.listen(controller.add);
    controller.onCancel = () => subscription.cancel();
    return controller.stream;
  }

  @override
  Future<Task> update(String id, TaskUpdate update) async {
    final int index = _tasks.indexWhere((Task t) => t.id == id);
    if (index == -1) throw StateError('Task not found: $id');

    final Task existing = _tasks[index];
    if (existing.archivedAt != null) {
      throw StateError('Archived tasks cannot be modified: $id');
    }
    if (update.status != null) {
      throw StateError(
        'Task status must be changed using complete or reopen: $id',
      );
    }
    if (existing.areDetailsLocked &&
        (update.title != null ||
            update.description != null ||
            update.clearDescription ||
            update.priority != null ||
            update.dueDate != null ||
            update.clearDueDate ||
            update.plannedDate != null ||
            update.clearPlannedDate ||
            update.goalId != null ||
            update.clearGoalId)) {
      throw StateError('Task details are locked after completion: $id');
    }
    final String newTitle = update.title == null
        ? existing.title
        : update.title!.trim();
    if (newTitle.isEmpty) throw ArgumentError('Task title must not be empty.');

    final Task updated = Task(
      id: existing.id,
      title: newTitle,
      description: update.clearDescription
          ? null
          : (update.description ?? existing.description),
      status: existing.status,
      priority: update.priority ?? existing.priority,
      dueDate: update.clearDueDate
          ? null
          : (update.dueDate ?? existing.dueDate),
      plannedDate: update.clearPlannedDate
          ? null
          : (update.plannedDate ?? existing.plannedDate),
      goalId: update.clearGoalId ? null : (update.goalId ?? existing.goalId),
      archivedAt: existing.archivedAt,
      createdAt: existing.createdAt,
      updatedAt: _clock(),
      completedAt: existing.completedAt,
    );
    _tasks[index] = updated;
    _emit();
    if (existing.plannedDate != updated.plannedDate) {
      _recordHistory(
        id,
        existing.plannedDate == null && updated.plannedDate != null
            ? TaskHistoryEventType.planned
            : TaskHistoryEventType.rescheduled,
        previousPlannedDate: existing.plannedDate,
        newPlannedDate: updated.plannedDate,
      );
    }
    if (existing.dueDate != updated.dueDate) {
      _recordHistory(
        id,
        TaskHistoryEventType.deadlineChanged,
        previousDueDate: existing.dueDate,
        newDueDate: updated.dueDate,
      );
    }
    if (existing.goalId != updated.goalId) {
      _recordHistory(
        id,
        TaskHistoryEventType.goalChanged,
        previousGoalId: existing.goalId,
        newGoalId: updated.goalId,
      );
    }
    return updated;
  }

  @override
  Future<bool> delete(String id) async {
    final int index = _tasks.indexWhere(
      (Task t) => t.id == id && t.deletedAt == null,
    );
    if (index == -1) return false;
    if (_tasks[index].archivedAt != null) {
      throw StateError('Archived tasks cannot be deleted: $id');
    }
    if (_tasks[index].status == TaskStatus.completed) {
      throw StateError('Completed tasks must be archived: $id');
    }
    _tasks[index] = Task(
      id: _tasks[index].id,
      title: _tasks[index].title,
      description: _tasks[index].description,
      status: _tasks[index].status,
      priority: _tasks[index].priority,
      dueDate: _tasks[index].dueDate,
      plannedDate: _tasks[index].plannedDate,
      goalId: _tasks[index].goalId,
      deletedAt: _clock(),
      archivedAt: _tasks[index].archivedAt,
      createdAt: _tasks[index].createdAt,
      updatedAt: _clock(),
      completedAt: _tasks[index].completedAt,
    );
    _emit();
    _recordHistory(
      id,
      TaskHistoryEventType.deleted,
      previousPlannedDate: _tasks[index].plannedDate,
      previousDueDate: _tasks[index].dueDate,
      previousStatus: _tasks[index].status.name,
    );
    return true;
  }

  @override
  Future<Task> archive(String id) async {
    final int index = _tasks.indexWhere(
      (Task task) => task.id == id && task.deletedAt == null,
    );
    if (index == -1) throw StateError('Task not found: $id');

    final Task existing = _tasks[index];
    if (existing.archivedAt != null) return existing;
    if (existing.status != TaskStatus.completed) {
      throw StateError('Only completed tasks can be archived: $id');
    }

    final DateTime now = _clock();
    final Task archived = Task(
      id: existing.id,
      title: existing.title,
      description: existing.description,
      status: existing.status,
      priority: existing.priority,
      dueDate: existing.dueDate,
      plannedDate: existing.plannedDate,
      deletedAt: existing.deletedAt,
      goalId: existing.goalId,
      archivedAt: now,
      createdAt: existing.createdAt,
      updatedAt: now,
      completedAt: existing.completedAt,
    );
    _tasks[index] = archived;
    _emit();
    _recordHistory(
      id,
      TaskHistoryEventType.archived,
      newPlannedDate: archived.plannedDate,
      newDueDate: archived.dueDate,
      previousStatus: archived.status.name,
      newStatus: archived.status.name,
    );
    return archived;
  }

  @override
  Future<Task> complete(String id) async {
    final int index = _tasks.indexWhere((Task t) => t.id == id);
    if (index == -1) throw StateError('Task not found: $id');

    final Task existing = _tasks[index];
    if (existing.status == TaskStatus.completed) return existing;
    if (existing.archivedAt != null) {
      throw StateError('Archived tasks cannot change status: $id');
    }
    final DateTime now = _clock();
    final Task completed = Task(
      id: existing.id,
      title: existing.title,
      description: existing.description,
      status: TaskStatus.completed,
      priority: existing.priority,
      dueDate: existing.dueDate,
      plannedDate: existing.plannedDate,
      goalId: existing.goalId,
      archivedAt: existing.archivedAt,
      createdAt: existing.createdAt,
      updatedAt: now,
      completedAt: existing.completedAt ?? now,
    );
    _tasks[index] = completed;
    _emit();
    _recordHistory(
      id,
      TaskHistoryEventType.completed,
      newPlannedDate: existing.plannedDate,
      newDueDate: existing.dueDate,
      previousStatus: existing.status.name,
      newStatus: TaskStatus.completed.name,
    );
    return completed;
  }

  @override
  Future<Task> reopen(String id) async {
    final int index = _tasks.indexWhere((Task t) => t.id == id);
    if (index == -1) throw StateError('Task not found: $id');

    final Task existing = _tasks[index];
    if (existing.status == TaskStatus.pending) return existing;
    if (existing.archivedAt != null) {
      throw StateError('Archived tasks cannot change status: $id');
    }
    final DateTime now = _clock();
    final Task reopened = Task(
      id: existing.id,
      title: existing.title,
      description: existing.description,
      status: TaskStatus.pending,
      priority: existing.priority,
      dueDate: existing.dueDate,
      plannedDate: existing.plannedDate,
      goalId: existing.goalId,
      archivedAt: existing.archivedAt,
      createdAt: existing.createdAt,
      updatedAt: now,
      completedAt: existing.completedAt ?? now,
    );
    _tasks[index] = reopened;
    _emit();
    _recordHistory(
      id,
      TaskHistoryEventType.reopened,
      newPlannedDate: existing.plannedDate,
      newDueDate: existing.dueDate,
      previousStatus: existing.status.name,
      newStatus: TaskStatus.pending.name,
    );
    return reopened;
  }

  @override
  Future<List<TaskHistoryEvent>> getHistoryForTask(String id) async =>
      _history.where((TaskHistoryEvent event) => event.taskId == id).toList();

  @override
  Future<List<TaskHistoryEvent>> getAllHistory() async =>
      List<TaskHistoryEvent>.unmodifiable(_history);

  @override
  Future<int> countCompletedTasksBetween({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) async {
    final Set<String> completedTaskIds = <String>{};
    for (final TaskHistoryEvent event in _history) {
      final DateTime occurredAtUtc = event.occurredAt.toUtc();
      if (event.eventType != TaskHistoryEventType.completed ||
          occurredAtUtc.isBefore(startInclusive.toUtc()) ||
          !occurredAtUtc.isBefore(endExclusive.toUtc())) {
        continue;
      }
      final Task? task = await getById(event.taskId);
      if (task?.status == TaskStatus.completed) {
        completedTaskIds.add(event.taskId);
      }
    }
    return completedTaskIds.length;
  }

  void dispose() {
    unawaited(_controller.close());
    unawaited(_goalTasksController.close());
    unawaited(_historyController.close());
    unawaited(_historyProjectionController.close());
  }
}
