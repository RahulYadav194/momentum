import 'package:drift/drift.dart';
import 'package:momentum/core/database/app_database.dart' as db;
import 'package:momentum/core/database/tables/goal_history_events.dart'
    as history;
import 'package:momentum/core/database/tables/goals.dart' as tables;
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/goals/domain/goal_history_event.dart';
import 'package:momentum/features/goals/domain/goal_repository.dart';
import 'package:uuid/uuid.dart';

class DriftGoalRepository implements GoalRepository {
  DriftGoalRepository(this._database);

  final db.AppDatabase _database;
  static const Uuid _uuid = Uuid();

  @override
  Future<Goal> create(GoalDraft draft) async {
    final String title = draft.title.trim();
    if (title.isEmpty) throw ArgumentError('Goal title must not be empty.');

    final DateTime now = DateTime.now();
    final String id = _uuid.v4();

    await _database.transaction(() async {
      await _database
          .into(_database.goals)
          .insert(
            db.GoalsCompanion.insert(
              id: id,
              title: title,
              description: Value(_normalizeDescription(draft.description)),
              targetDate: Value(draft.targetDate),
              status: const Value(tables.GoalStatus.active),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _insertEvent(
        goalId: id,
        eventType: history.GoalHistoryEventType.created,
        occurredAt: now,
        newStatus: tables.GoalStatus.active,
      );
    });

    return Goal(
      id: id,
      title: title,
      description: _normalizeDescription(draft.description),
      targetDate: draft.targetDate,
      status: tables.GoalStatus.active,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<Goal?> getById(String id) async {
    final db.Goal? row = await (_database.select(
      _database.goals,
    )..where((tables.Goals goal) => goal.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<List<Goal>> getAll() async {
    final rows =
        await (_database.select(_database.goals)..orderBy([
              (tables.Goals goal) => OrderingTerm.desc(goal.createdAt),
              (tables.Goals goal) => OrderingTerm.asc(goal.id),
            ]))
            .get();
    return rows.map(_toDomain).toList();
  }

  @override
  Stream<List<Goal>> watchAll() {
    return (_database.select(_database.goals)..orderBy([
          (tables.Goals goal) => OrderingTerm.desc(goal.createdAt),
          (tables.Goals goal) => OrderingTerm.asc(goal.id),
        ]))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Stream<Goal?> watchById(String id) {
    return (_database.select(_database.goals)
          ..where((tables.Goals goal) => goal.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _toDomain(row));
  }

  @override
  Future<Goal> update(String id, GoalUpdate update) async {
    return _database.transaction(() async {
      final db.Goal? existing = await (_database.select(
        _database.goals,
      )..where((tables.Goals goal) => goal.id.equals(id))).getSingleOrNull();
      if (existing == null) throw StateError('Goal not found: $id');
      if (existing.archivedAt != null) {
        throw StateError('Archived goals cannot be modified: $id');
      }

      final String? title = update.title?.trim();
      if (title != null && title.isEmpty) {
        throw ArgumentError('Goal title must not be empty.');
      }
      final String? description = update.clearDescription
          ? null
          : (update.description == null
                ? existing.description
                : _normalizeDescription(update.description));
      final DateTime? targetDate = update.clearTargetDate
          ? null
          : (update.targetDate ?? existing.targetDate);
      final DateTime now = DateTime.now();

      final int updatedRows =
          await (_database.update(_database.goals)..where(
                (tables.Goals goal) =>
                    goal.id.equals(id) & goal.archivedAt.isNull(),
              ))
              .write(
                db.GoalsCompanion(
                  title: title == null ? const Value.absent() : Value(title),
                  description: update.clearDescription
                      ? const Value(null)
                      : (update.description == null
                            ? const Value.absent()
                            : Value(_normalizeDescription(update.description))),
                  targetDate: update.clearTargetDate
                      ? const Value(null)
                      : (update.targetDate == null
                            ? const Value.absent()
                            : Value(update.targetDate)),
                  updatedAt: Value(now),
                ),
              );
      if (updatedRows == 0) {
        throw StateError('Goal changed while updating: $id');
      }

      return Goal(
        id: existing.id,
        title: title ?? existing.title,
        description: description,
        targetDate: targetDate,
        status: existing.status,
        createdAt: existing.createdAt,
        updatedAt: now,
        completedAt: existing.completedAt,
        archivedAt: existing.archivedAt,
      );
    });
  }

  @override
  Future<Goal> complete(String id) => _transitionStatus(
    id: id,
    expectedStatus: tables.GoalStatus.active,
    newStatus: tables.GoalStatus.completed,
    eventType: history.GoalHistoryEventType.completed,
  );

  @override
  Future<Goal> reopen(String id) => _transitionStatus(
    id: id,
    expectedStatus: tables.GoalStatus.completed,
    newStatus: tables.GoalStatus.active,
    eventType: history.GoalHistoryEventType.reopened,
  );

  Future<Goal> _transitionStatus({
    required String id,
    required tables.GoalStatus expectedStatus,
    required tables.GoalStatus newStatus,
    required history.GoalHistoryEventType eventType,
  }) async {
    final DateTime now = DateTime.now();
    return _database.transaction(() async {
      final db.Goal? existing = await (_database.select(
        _database.goals,
      )..where((tables.Goals goal) => goal.id.equals(id))).getSingleOrNull();
      if (existing == null) throw StateError('Goal not found: $id');
      if (existing.status == newStatus) return _toDomain(existing);
      if (existing.archivedAt != null) {
        throw StateError('Archived goals must be restored first: $id');
      }

      final int updatedRows =
          await (_database.update(_database.goals)..where(
                (tables.Goals goal) =>
                    goal.id.equals(id) &
                    goal.archivedAt.isNull() &
                    goal.status.equals(expectedStatus.name),
              ))
              .write(
                db.GoalsCompanion(
                  status: Value(newStatus),
                  completedAt: newStatus == tables.GoalStatus.completed
                      ? Value(now)
                      : const Value(null),
                  updatedAt: Value(now),
                ),
              );
      if (updatedRows == 0) {
        throw StateError('Goal changed while transitioning: $id');
      }

      await _insertEvent(
        goalId: id,
        eventType: eventType,
        occurredAt: now,
        previousStatus: existing.status,
        newStatus: newStatus,
      );
      final db.Goal updated = await (_database.select(
        _database.goals,
      )..where((tables.Goals goal) => goal.id.equals(id))).getSingle();
      return _toDomain(updated);
    });
  }

  @override
  Future<Goal> archive(String id) {
    return _setArchived(id, archived: true);
  }

  @override
  Future<Goal> restore(String id) {
    return _setArchived(id, archived: false);
  }

  Future<Goal> _setArchived(String id, {required bool archived}) async {
    final DateTime now = DateTime.now();
    return _database.transaction(() async {
      final db.Goal? existing = await (_database.select(
        _database.goals,
      )..where((tables.Goals goal) => goal.id.equals(id))).getSingleOrNull();
      if (existing == null) throw StateError('Goal not found: $id');
      if ((existing.archivedAt != null) == archived) {
        return _toDomain(existing);
      }

      final int updatedRows =
          await (_database.update(_database.goals)..where((tables.Goals goal) {
                final Expression<bool> isCurrentState = goal.id.equals(id);
                return isCurrentState &
                    (archived
                        ? goal.archivedAt.isNull()
                        : goal.archivedAt.isNotNull());
              }))
              .write(
                db.GoalsCompanion(
                  archivedAt: Value(archived ? now : null),
                  updatedAt: Value(now),
                ),
              );
      if (updatedRows == 0) {
        throw StateError('Goal changed while updating archive state: $id');
      }

      await _insertEvent(
        goalId: id,
        eventType: archived
            ? history.GoalHistoryEventType.archived
            : history.GoalHistoryEventType.restored,
        occurredAt: now,
        previousStatus: existing.status,
        newStatus: existing.status,
      );
      final db.Goal updated = await (_database.select(
        _database.goals,
      )..where((tables.Goals goal) => goal.id.equals(id))).getSingle();
      return _toDomain(updated);
    });
  }

  @override
  Future<List<GoalHistoryEvent>> getHistoryForGoal(String id) async {
    final rows =
        await (_database.select(_database.goalHistoryEvents)
              ..where(
                (history.GoalHistoryEvents event) => event.goalId.equals(id),
              )
              ..orderBy([
                (history.GoalHistoryEvents event) =>
                    OrderingTerm.asc(event.occurredAt),
                (history.GoalHistoryEvents event) => OrderingTerm.asc(event.id),
              ]))
            .get();
    return rows.map(_toHistoryEvent).toList();
  }

  @override
  Stream<List<GoalHistoryEvent>> watchHistoryForGoal(String id) {
    return (_database.select(_database.goalHistoryEvents)
          ..where((history.GoalHistoryEvents event) => event.goalId.equals(id))
          ..orderBy([
            (history.GoalHistoryEvents event) =>
                OrderingTerm.asc(event.occurredAt),
            (history.GoalHistoryEvents event) => OrderingTerm.asc(event.id),
          ]))
        .watch()
        .map((rows) => rows.map(_toHistoryEvent).toList());
  }

  Future<void> _insertEvent({
    required String goalId,
    required history.GoalHistoryEventType eventType,
    required DateTime occurredAt,
    tables.GoalStatus? previousStatus,
    tables.GoalStatus? newStatus,
  }) {
    return _database
        .into(_database.goalHistoryEvents)
        .insert(
          db.GoalHistoryEventsCompanion.insert(
            id: _uuid.v4(),
            goalId: goalId,
            eventType: eventType,
            occurredAt: occurredAt,
            previousStatus: Value(previousStatus?.name),
            newStatus: Value(newStatus?.name),
          ),
        );
  }

  Goal _toDomain(db.Goal row) => Goal(
    id: row.id,
    title: row.title,
    description: row.description,
    targetDate: row.targetDate,
    status: row.status,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    completedAt: row.completedAt,
    archivedAt: row.archivedAt,
  );

  GoalHistoryEvent _toHistoryEvent(db.GoalHistoryEvent row) => GoalHistoryEvent(
    id: row.id,
    goalId: row.goalId,
    eventType: row.eventType,
    occurredAt: row.occurredAt,
    previousStatus: row.previousStatus == null
        ? null
        : tables.GoalStatus.values.byName(row.previousStatus!),
    newStatus: row.newStatus == null
        ? null
        : tables.GoalStatus.values.byName(row.newStatus!),
  );

  String? _normalizeDescription(String? value) {
    if (value == null) return null;
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
