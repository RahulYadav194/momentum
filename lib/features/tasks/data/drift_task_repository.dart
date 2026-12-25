import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:momentum/core/database/app_database.dart' as db;
import 'package:momentum/core/database/tables/goals.dart' as goals;
import 'package:momentum/core/database/tables/task_history_events.dart' as hist;
import 'package:momentum/core/database/tables/tasks.dart' as tables;
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';
import 'package:momentum/features/tasks/domain/task_repository.dart';
import 'package:uuid/uuid.dart';

class DriftTaskRepository implements TaskRepository {
  DriftTaskRepository(this._database);

  final db.AppDatabase _database;
  static const Uuid _uuid = Uuid();

  @override
  Future<Task> create(TaskDraft draft) async {
    final String title = draft.title.trim();
    if (title.isEmpty) throw ArgumentError('Task title must not be empty.');

    final DateTime now = DateTime.now();
    final String id = _uuid.v4();

    try {
      await _database.transaction(() async {
        if (draft.goalId != null) {
          await _validateAssignableGoal(draft.goalId!);
        }
        await _database
            .into(_database.tasks)
            .insert(
              db.TasksCompanion.insert(
                id: id,
                title: title,
                description: _valueOrNull(draft.description?.trim()),
                status: const Value(tables.TaskStatus.pending),
                priority: Value(draft.priority),
                dueDate: Value(draft.dueDate),
                plannedDate: Value(draft.plannedDate),
                goalId: Value(draft.goalId),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await _database
            .into(_database.taskHistoryEvents)
            .insert(
              db.TaskHistoryEventsCompanion.insert(
                id: _uuid.v4(),
                taskId: id,
                eventType: hist.TaskHistoryEventType.created,
                occurredAt: now,
                newPlannedDate: Value(draft.plannedDate),
                newDueDate: Value(draft.dueDate),
                newStatus: const Value('pending'),
                newGoalId: Value(draft.goalId),
              ),
            );
      });
    } on SqliteException {
      throw const TaskPersistenceException();
    }

    return Task(
      id: id,
      title: title,
      description: _normalizeDescription(draft.description),
      status: tables.TaskStatus.pending,
      priority: draft.priority,
      dueDate: draft.dueDate,
      plannedDate: draft.plannedDate,
      goalId: draft.goalId,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<Task?> getById(String id) async {
    final db.Task? row =
        await (_database.select(_database.tasks)..where(
              (tables.Tasks t) => t.id.equals(id) & t.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<List<Task>> getAll() async {
    final rows =
        await (_database.select(_database.tasks)
              ..where(
                (tables.Tasks t) =>
                    t.deletedAt.isNull() & t.archivedAt.isNull(),
              )
              ..orderBy([(tables.Tasks t) => OrderingTerm.desc(t.createdAt)]))
            .get();
    return rows.map(_toDomain).toList();
  }

  @override
  Future<List<Task>> getTasksForGoal(String goalId) async {
    final rows =
        await (_database.select(_database.tasks)
              ..where((tables.Tasks task) => task.goalId.equals(goalId))
              ..orderBy([
                (tables.Tasks task) => OrderingTerm.desc(task.createdAt),
                (tables.Tasks task) => OrderingTerm.asc(task.id),
              ]))
            .get();
    return rows.map(_toDomain).toList();
  }

  @override
  Stream<List<Task>> watchAll() {
    return (_database.select(_database.tasks)
          ..where(
            (tables.Tasks t) => t.deletedAt.isNull() & t.archivedAt.isNull(),
          )
          ..orderBy([(tables.Tasks t) => OrderingTerm.desc(t.createdAt)]))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Stream<List<Task>> watchTasksForGoal(String goalId) {
    return (_database.select(_database.tasks)
          ..where((tables.Tasks task) => task.goalId.equals(goalId))
          ..orderBy([
            (tables.Tasks task) => OrderingTerm.desc(task.createdAt),
            (tables.Tasks task) => OrderingTerm.asc(task.id),
          ]))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Stream<Task?> watchById(String id) {
    return (_database.select(_database.tasks)
          ..where((tables.Tasks t) => t.id.equals(id) & t.deletedAt.isNull()))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _toDomain(row));
  }

  @override
  Future<Task> update(String id, TaskUpdate update) async {
    return _database.transaction(() async {
      final db.Task? existing =
          await (_database.select(_database.tasks)..where(
                (tables.Tasks t) => t.id.equals(id) & t.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (existing == null) throw StateError('Task not found: $id');
      if (existing.archivedAt != null) {
        throw StateError('Archived tasks cannot be modified: $id');
      }
      if (update.status != null) {
        throw StateError(
          'Task status must be changed using complete or reopen: $id',
        );
      }

      final bool changesDetails =
          update.title != null ||
          update.description != null ||
          update.clearDescription ||
          update.priority != null ||
          update.dueDate != null ||
          update.clearDueDate ||
          update.plannedDate != null ||
          update.clearPlannedDate ||
          update.goalId != null ||
          update.clearGoalId;
      if (changesDetails &&
          (existing.status == tables.TaskStatus.completed ||
              existing.completedAt != null)) {
        throw StateError('Task details are locked after completion: $id');
      }

      final String? newTitle = update.title?.trim();
      if (newTitle != null && newTitle.isEmpty) {
        throw ArgumentError('Task title must not be empty.');
      }

      final DateTime now = DateTime.now();
      final DateTime? newDueDate = update.clearDueDate
          ? null
          : (update.dueDate ?? existing.dueDate);
      final DateTime? newPlannedDate = update.clearPlannedDate
          ? null
          : (update.plannedDate ?? existing.plannedDate);
      final String? newGoalId = update.clearGoalId
          ? null
          : (update.goalId ?? existing.goalId);

      final bool plannedChanged = newPlannedDate != existing.plannedDate;
      final bool dueChanged = newDueDate != existing.dueDate;
      final bool goalChanged = newGoalId != existing.goalId;

      if (goalChanged && newGoalId != null) {
        await _validateAssignableGoal(newGoalId);
      }

      final int updatedRows =
          await (_database.update(_database.tasks)..where((tables.Tasks t) {
                final Expression<bool> isAvailable =
                    t.id.equals(id) &
                    t.deletedAt.isNull() &
                    t.archivedAt.isNull();
                if (!changesDetails) return isAvailable;
                return isAvailable &
                    t.status.equals(tables.TaskStatus.pending.name) &
                    t.completedAt.isNull();
              }))
              .write(
                db.TasksCompanion(
                  title: newTitle == null
                      ? const Value.absent()
                      : Value(newTitle),
                  description: update.clearDescription
                      ? const Value(null)
                      : (update.description == null
                            ? const Value.absent()
                            : Value(_normalizeDescription(update.description))),
                  priority: update.priority == null
                      ? const Value.absent()
                      : Value(update.priority!),
                  dueDate: update.clearDueDate
                      ? const Value(null)
                      : (update.dueDate == null
                            ? const Value.absent()
                            : Value(update.dueDate)),
                  plannedDate: update.clearPlannedDate
                      ? const Value(null)
                      : (update.plannedDate == null
                            ? const Value.absent()
                            : Value(update.plannedDate)),
                  goalId: update.clearGoalId
                      ? const Value(null)
                      : (update.goalId == null
                            ? const Value.absent()
                            : Value(update.goalId)),
                  updatedAt: Value(now),
                ),
              );
      if (updatedRows == 0) {
        final db.Task? current =
            await (_database.select(_database.tasks)..where(
                  (tables.Tasks t) => t.id.equals(id) & t.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (current == null) throw StateError('Task not found: $id');
        if (current.archivedAt != null) {
          throw StateError('Archived tasks cannot be modified: $id');
        }
        if (changesDetails &&
            (current.status == tables.TaskStatus.completed ||
                current.completedAt != null)) {
          throw StateError('Task details are locked after completion: $id');
        }
        throw StateError('Task changed while updating: $id');
      }

      if (plannedChanged) {
        await _database
            .into(_database.taskHistoryEvents)
            .insert(
              db.TaskHistoryEventsCompanion.insert(
                id: _uuid.v4(),
                taskId: id,
                eventType:
                    existing.plannedDate == null && newPlannedDate != null
                    ? hist.TaskHistoryEventType.planned
                    : hist.TaskHistoryEventType.rescheduled,
                occurredAt: now,
                previousPlannedDate: Value(existing.plannedDate),
                newPlannedDate: Value(newPlannedDate),
              ),
            );
      }
      if (dueChanged) {
        await _database
            .into(_database.taskHistoryEvents)
            .insert(
              db.TaskHistoryEventsCompanion.insert(
                id: _uuid.v4(),
                taskId: id,
                eventType: hist.TaskHistoryEventType.deadlineChanged,
                occurredAt: now,
                previousDueDate: Value(existing.dueDate),
                newDueDate: Value(newDueDate),
              ),
            );
      }
      if (goalChanged) {
        await _database
            .into(_database.taskHistoryEvents)
            .insert(
              db.TaskHistoryEventsCompanion.insert(
                id: _uuid.v4(),
                taskId: id,
                eventType: hist.TaskHistoryEventType.goalChanged,
                occurredAt: now,
                previousGoalId: Value(existing.goalId),
                newGoalId: Value(newGoalId),
              ),
            );
      }
      return Task(
        id: existing.id,
        title: newTitle ?? existing.title,
        description: update.clearDescription
            ? null
            : (update.description ?? existing.description),
        status: existing.status,
        priority: update.priority ?? existing.priority,
        dueDate: newDueDate,
        plannedDate: newPlannedDate,
        goalId: newGoalId,
        archivedAt: existing.archivedAt,
        createdAt: existing.createdAt,
        updatedAt: now,
        completedAt: existing.completedAt,
      );
    });
  }

  @override
  Future<bool> delete(String id) async {
    final DateTime now = DateTime.now();
    return _database.transaction(() async {
      final db.Task? existing =
          await (_database.select(_database.tasks)..where(
                (tables.Tasks t) => t.id.equals(id) & t.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (existing == null) return false;
      if (existing.archivedAt != null) {
        throw StateError('Archived tasks cannot be deleted: $id');
      }
      if (existing.status == tables.TaskStatus.completed) {
        throw StateError('Completed tasks must be archived: $id');
      }

      final int updatedRows =
          await (_database.update(_database.tasks)..where(
                (tables.Tasks t) =>
                    t.id.equals(id) &
                    t.deletedAt.isNull() &
                    t.archivedAt.isNull() &
                    t.status.equals(tables.TaskStatus.pending.name),
              ))
              .write(
                db.TasksCompanion(deletedAt: Value(now), updatedAt: Value(now)),
              );
      if (updatedRows == 0) {
        final db.Task? current =
            await (_database.select(_database.tasks)..where(
                  (tables.Tasks t) => t.id.equals(id) & t.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (current == null) return false;
        if (current.archivedAt != null) {
          throw StateError('Archived tasks cannot be deleted: $id');
        }
        if (current.status == tables.TaskStatus.completed) {
          throw StateError('Completed tasks must be archived: $id');
        }
        return false;
      }

      await _database
          .into(_database.taskHistoryEvents)
          .insert(
            db.TaskHistoryEventsCompanion.insert(
              id: _uuid.v4(),
              taskId: id,
              eventType: hist.TaskHistoryEventType.deleted,
              occurredAt: now,
              previousPlannedDate: Value(existing.plannedDate),
              previousDueDate: Value(existing.dueDate),
              previousStatus: Value(existing.status.name),
            ),
          );
      return true;
    });
  }

  @override
  Future<Task> archive(String id) async {
    final DateTime now = DateTime.now();
    return _database.transaction(() async {
      final int updatedRows =
          await (_database.update(_database.tasks)..where(
                (tables.Tasks task) =>
                    task.id.equals(id) &
                    task.deletedAt.isNull() &
                    task.archivedAt.isNull() &
                    task.status.equals(tables.TaskStatus.completed.name),
              ))
              .write(
                db.TasksCompanion(
                  archivedAt: Value(now),
                  updatedAt: Value(now),
                ),
              );

      if (updatedRows == 0) {
        final db.Task? current =
            await (_database.select(_database.tasks)..where(
                  (tables.Tasks task) =>
                      task.id.equals(id) & task.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (current == null) throw StateError('Task not found: $id');
        if (current.archivedAt != null) return _toDomain(current);
        throw StateError('Only completed tasks can be archived: $id');
      }

      final db.Task archived = await (_database.select(
        _database.tasks,
      )..where((tables.Tasks task) => task.id.equals(id))).getSingle();
      await _database
          .into(_database.taskHistoryEvents)
          .insert(
            db.TaskHistoryEventsCompanion.insert(
              id: _uuid.v4(),
              taskId: id,
              eventType: hist.TaskHistoryEventType.archived,
              occurredAt: now,
              newPlannedDate: Value(archived.plannedDate),
              newDueDate: Value(archived.dueDate),
              previousStatus: Value(archived.status.name),
              newStatus: Value(archived.status.name),
            ),
          );
      return _toDomain(archived);
    });
  }

  @override
  Future<Task> complete(String id) => _transitionStatus(
    id: id,
    expectedStatus: tables.TaskStatus.pending,
    newStatus: tables.TaskStatus.completed,
    eventType: hist.TaskHistoryEventType.completed,
  );

  @override
  Future<Task> reopen(String id) => _transitionStatus(
    id: id,
    expectedStatus: tables.TaskStatus.completed,
    newStatus: tables.TaskStatus.pending,
    eventType: hist.TaskHistoryEventType.reopened,
  );

  Future<Task> _transitionStatus({
    required String id,
    required tables.TaskStatus expectedStatus,
    required tables.TaskStatus newStatus,
    required hist.TaskHistoryEventType eventType,
  }) async {
    final DateTime now = DateTime.now();

    return _database.transaction(() async {
      final db.Task? existing =
          await (_database.select(_database.tasks)..where(
                (tables.Tasks task) =>
                    task.id.equals(id) & task.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      final int updatedRows =
          await (_database.update(_database.tasks)..where(
                (tables.Tasks task) =>
                    task.id.equals(id) &
                    task.deletedAt.isNull() &
                    task.archivedAt.isNull() &
                    task.status.equals(expectedStatus.name),
              ))
              .write(
                db.TasksCompanion(
                  status: Value(newStatus),
                  completedAt: newStatus == tables.TaskStatus.completed
                      ? Value(existing?.completedAt ?? now)
                      : const Value.absent(),
                  updatedAt: Value(now),
                ),
              );

      if (updatedRows == 0) {
        final db.Task? current =
            await (_database.select(_database.tasks)..where(
                  (tables.Tasks task) =>
                      task.id.equals(id) & task.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (current == null) throw StateError('Task not found: $id');
        if (current.status == newStatus) return _toDomain(current);
        if (current.archivedAt != null) {
          throw StateError('Archived tasks cannot change status: $id');
        }
        throw StateError('Task status changed while transitioning: $id');
      }

      final db.Task updated =
          await (_database.select(_database.tasks)..where(
                (tables.Tasks task) =>
                    task.id.equals(id) & task.deletedAt.isNull(),
              ))
              .getSingle();

      await _database
          .into(_database.taskHistoryEvents)
          .insert(
            db.TaskHistoryEventsCompanion.insert(
              id: _uuid.v4(),
              taskId: id,
              eventType: eventType,
              occurredAt: now,
              newPlannedDate: Value(updated.plannedDate),
              newDueDate: Value(updated.dueDate),
              previousStatus: Value(expectedStatus.name),
              newStatus: Value(newStatus.name),
            ),
          );

      return Task(
        id: updated.id,
        title: updated.title,
        description: updated.description,
        status: newStatus,
        priority: updated.priority,
        dueDate: updated.dueDate,
        plannedDate: updated.plannedDate,
        goalId: updated.goalId,
        deletedAt: updated.deletedAt,
        archivedAt: updated.archivedAt,
        createdAt: updated.createdAt,
        updatedAt: now,
        completedAt: updated.completedAt,
      );
    });
  }

  @override
  Future<List<TaskHistoryEvent>> getHistoryForTask(String id) async {
    final rows =
        await (_database.select(_database.taskHistoryEvents)
              ..where((hist.TaskHistoryEvents t) => t.taskId.equals(id))
              ..orderBy([
                (hist.TaskHistoryEvents t) => OrderingTerm.asc(t.occurredAt),
              ]))
            .get();
    return rows.map(_toHistory).toList();
  }

  @override
  Future<List<TaskHistoryEvent>> getAllHistory() async {
    final rows =
        await (_database.select(_database.taskHistoryEvents)..orderBy([
              (hist.TaskHistoryEvents t) => OrderingTerm.asc(t.occurredAt),
            ]))
            .get();
    return rows.map(_toHistory).toList();
  }

  @override
  Future<int> countCompletedTasksBetween({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) async {
    if (!startInclusive.isBefore(endExclusive)) {
      throw ArgumentError('The start of the interval must precede its end.');
    }

    final Expression<int> completedTaskCount = _database.tasks.id.count(
      distinct: true,
    );
    final query =
        _database.selectOnly(_database.tasks).join(<Join>[
            innerJoin(
              _database.taskHistoryEvents,
              _database.tasks.id.equalsExp(_database.taskHistoryEvents.taskId),
            ),
          ])
          ..addColumns([completedTaskCount])
          ..where(
            _database.taskHistoryEvents.eventType.equals(
                  hist.TaskHistoryEventType.completed.name,
                ) &
                _database.taskHistoryEvents.occurredAt.isBiggerOrEqualValue(
                  startInclusive,
                ) &
                _database.taskHistoryEvents.occurredAt.isSmallerThanValue(
                  endExclusive,
                ) &
                _database.tasks.status.equals(tables.TaskStatus.completed.name),
          );

    final result = await query.getSingle();
    return result.read(completedTaskCount)!;
  }

  @override
  Stream<List<TaskHistoryEvent>> watchAllHistory() {
    return (_database.select(_database.taskHistoryEvents)..orderBy([
          (hist.TaskHistoryEvents t) => OrderingTerm.asc(t.occurredAt),
        ]))
        .watch()
        .map((rows) => rows.map(_toHistory).toList());
  }

  @override
  Stream<List<TaskHistoryEntry>> watchAllHistoryWithTaskTitles() {
    final query = _database.select(_database.taskHistoryEvents).join([
      leftOuterJoin(
        _database.tasks,
        _database.tasks.id.equalsExp(_database.taskHistoryEvents.taskId),
      ),
    ])..orderBy([OrderingTerm.asc(_database.taskHistoryEvents.occurredAt)]);

    return query.watch().map(
      (rows) => rows.map((row) {
        final db.TaskHistoryEvent event = row.readTable(
          _database.taskHistoryEvents,
        );
        final db.Task? task = row.readTableOrNull(_database.tasks);
        return TaskHistoryEntry(
          event: _toHistory(event),
          taskTitle: task?.title,
        );
      }).toList(),
    );
  }

  Task _toDomain(db.Task row) {
    return Task(
      id: row.id,
      title: row.title,
      description: row.description,
      status: row.status,
      priority: row.priority,
      dueDate: row.dueDate,
      plannedDate: row.plannedDate,
      goalId: row.goalId,
      deletedAt: row.deletedAt,
      archivedAt: row.archivedAt,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      completedAt: row.completedAt,
    );
  }

  TaskHistoryEvent _toHistory(db.TaskHistoryEvent row) {
    return TaskHistoryEvent(
      id: row.id,
      taskId: row.taskId,
      eventType: row.eventType,
      occurredAt: row.occurredAt,
      previousPlannedDate: row.previousPlannedDate,
      newPlannedDate: row.newPlannedDate,
      previousDueDate: row.previousDueDate,
      newDueDate: row.newDueDate,
      previousStatus: row.previousStatus,
      newStatus: row.newStatus,
      previousGoalId: row.previousGoalId,
      newGoalId: row.newGoalId,
    );
  }

  Future<void> _validateAssignableGoal(String id) async {
    final db.Goal? goal = await (_database.select(
      _database.goals,
    )..where((goals.Goals row) => row.id.equals(id))).getSingleOrNull();
    if (goal == null) throw StateError('Goal not found: $id');
    if (goal.status != goals.GoalStatus.active || goal.archivedAt != null) {
      throw StateError('Tasks can only be assigned to active goals: $id');
    }
  }

  String? _normalizeDescription(String? value) {
    if (value == null) return null;
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Value<String?> _valueOrNull(String? value) {
    return Value(_normalizeDescription(value));
  }
}
