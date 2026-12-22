import 'package:drift/drift.dart';
import 'package:momentum/core/database/app_database.dart' as db;
import 'package:momentum/core/database/tables/task_history_events.dart'
    as history;
import 'package:momentum/core/database/tables/tasks.dart' as tasks;
import 'package:momentum/features/progress/domain/progress_analytics.dart';
import 'package:momentum/features/progress/domain/progress_analytics_repository.dart';
import 'package:momentum/features/progress/domain/progress_period.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

class DriftProgressAnalyticsRepository implements ProgressAnalyticsRepository {
  DriftProgressAnalyticsRepository(this._database);

  static const int _streakBatchDayCount = 30;
  static const List<history.TaskHistoryEventType> _recentEventTypes =
      <history.TaskHistoryEventType>[
        history.TaskHistoryEventType.created,
        history.TaskHistoryEventType.completed,
        history.TaskHistoryEventType.reopened,
      ];
  static final List<String> _recentEventTypeNames = _recentEventTypes
      .map((history.TaskHistoryEventType eventType) => eventType.name)
      .toList(growable: false);

  final db.AppDatabase _database;

  @override
  Stream<List<TaskHistoryEvent>> watchCompletions(ProgressDateRange range) {
    final query = _database.select(_database.taskHistoryEvents)
      ..where(
        (history.TaskHistoryEvents event) =>
            event.eventType.equals(
              history.TaskHistoryEventType.completed.name,
            ) &
            event.occurredAt.isBiggerOrEqualValue(range.startUtc) &
            event.occurredAt.isSmallerThanValue(range.endUtcExclusive),
      )
      ..orderBy([
        (history.TaskHistoryEvents event) => OrderingTerm.asc(event.occurredAt),
        (history.TaskHistoryEvents event) => OrderingTerm.asc(event.id),
      ]);
    return query.watch().map(
      (List<db.TaskHistoryEvent> rows) => rows.map(_toDomain).toList(),
    );
  }

  @override
  Stream<int> watchPendingTaskCount() {
    final Expression<int> count = _database.tasks.id.count();
    final query = _database.selectOnly(_database.tasks)
      ..addColumns([count])
      ..where(
        _database.tasks.status.equals(tasks.TaskStatus.pending.name) &
            _database.tasks.archivedAt.isNull() &
            _database.tasks.deletedAt.isNull(),
      );
    return query.watchSingle().map((TypedResult row) => row.read(count) ?? 0);
  }

  @override
  Stream<int> watchCurrentStreak({required DateTime now}) {
    final query = _database.select(_database.taskHistoryEvents)
      ..where(
        (history.TaskHistoryEvents event) =>
            event.eventType.equals(history.TaskHistoryEventType.completed.name),
      )
      ..orderBy([
        (history.TaskHistoryEvents event) =>
            OrderingTerm.desc(event.occurredAt),
        (history.TaskHistoryEvents event) => OrderingTerm.desc(event.id),
      ])
      ..limit(1);

    return query.watch().asyncMap((_) => _readCurrentStreak(now.toLocal()));
  }

  @override
  Stream<List<TaskHistoryEntry>> watchRecentActivity({required int limit}) {
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Must be greater than zero.');
    }

    final query =
        _database.select(_database.taskHistoryEvents).join([
            leftOuterJoin(
              _database.tasks,
              _database.tasks.id.equalsExp(_database.taskHistoryEvents.taskId),
            ),
          ])
          ..where(
            _database.taskHistoryEvents.eventType.isIn(_recentEventTypeNames),
          )
          ..orderBy([
            OrderingTerm.desc(_database.taskHistoryEvents.occurredAt),
            OrderingTerm.desc(_database.taskHistoryEvents.id),
          ])
          ..limit(limit);

    return query.watch().map(
      (List<TypedResult> rows) => rows.map((TypedResult row) {
        final db.TaskHistoryEvent event = row.readTable(
          _database.taskHistoryEvents,
        );
        final db.Task? task = row.readTableOrNull(_database.tasks);
        return TaskHistoryEntry(
          event: _toDomain(event),
          taskTitle: task?.title,
        );
      }).toList(),
    );
  }

  Future<int> _readCurrentStreak(DateTime now) async {
    final DateTime today = _localDateOnly(now);
    final List<DateTime> activeDateMarkers = <DateTime>[];
    DateTime endDateExclusive = DateTime(
      today.year,
      today.month,
      today.day + 1,
    );
    bool hasStreakAnchor = false;

    while (true) {
      final DateTime startDate = DateTime(
        endDateExclusive.year,
        endDateExclusive.month,
        endDateExclusive.day - _streakBatchDayCount,
      );
      final List<bool> activeDays = await _readCompletionDayFlags(startDate);

      for (int index = _streakBatchDayCount - 1; index >= 0; index--) {
        final DateTime date = DateTime(
          startDate.year,
          startDate.month,
          startDate.day + index,
        );
        final bool isActive = activeDays[index];

        if (!hasStreakAnchor && _sameDate(date, today) && !isActive) {
          continue;
        }
        if (!isActive) {
          return hasStreakAnchor
              ? calculateCurrentStreak(
                  completionEvents: activeDateMarkers,
                  now: now,
                )
              : 0;
        }

        hasStreakAnchor = true;
        activeDateMarkers.add(date);
      }

      endDateExclusive = startDate;
    }
  }

  Future<List<bool>> _readCompletionDayFlags(DateTime firstLocalDate) async {
    final List<String> valueRows = <String>[];
    final List<Variable> variables = <Variable>[];
    for (int index = 0; index < _streakBatchDayCount; index++) {
      final DateTime startLocal = DateTime(
        firstLocalDate.year,
        firstLocalDate.month,
        firstLocalDate.day + index,
      );
      final DateTime endLocal = DateTime(
        startLocal.year,
        startLocal.month,
        startLocal.day + 1,
      );
      valueRows.add('(?, ?, ?)');
      variables
        ..add(Variable<int>(index))
        ..add(Variable<DateTime>(startLocal.toUtc()))
        ..add(Variable<DateTime>(endLocal.toUtc()));
    }

    final List<QueryRow> rows = await _database.customSelect('''
          WITH local_days(day_index, start_utc, end_utc) AS (
            VALUES ${valueRows.join(', ')}
          )
          SELECT day_index,
                 EXISTS (
                   SELECT 1
                   FROM task_history_events
                   WHERE event_type = 'completed'
                     AND occurred_at >= local_days.start_utc
                     AND occurred_at < local_days.end_utc
                 ) AS is_active
          FROM local_days
          ORDER BY day_index
          ''', variables: variables).get();

    return rows
        .map((QueryRow row) => row.read<int>('is_active') != 0)
        .toList(growable: false);
  }

  TaskHistoryEvent _toDomain(db.TaskHistoryEvent row) {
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

  DateTime _localDateOnly(DateTime value) {
    final DateTime local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  bool _sameDate(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
