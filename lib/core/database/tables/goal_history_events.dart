import 'package:drift/drift.dart';

import 'goals.dart';

/// Lifecycle events retained for a goal.
enum GoalHistoryEventType { created, completed, reopened, archived, restored }

@TableIndex(name: 'idx_goal_history_events_goal_id', columns: {#goalId})
@TableIndex(name: 'idx_goal_history_events_occurred_at', columns: {#occurredAt})
class GoalHistoryEvents extends Table {
  TextColumn get id => text()();
  TextColumn get goalId =>
      text().references(Goals, #id, onDelete: KeyAction.restrict)();
  TextColumn get eventType => text().map(
    const EnumNameConverter<GoalHistoryEventType>(GoalHistoryEventType.values),
  )();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get previousStatus => text().nullable()();
  TextColumn get newStatus => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
