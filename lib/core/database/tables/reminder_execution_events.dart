import 'package:drift/drift.dart';

@TableIndex(
  name: 'idx_reminder_execution_events_opportunity',
  columns: {#opportunityKey, #occurredAtUtcMs},
)
@TableIndex(
  name: 'idx_reminder_execution_events_occurred_at',
  columns: {#occurredAtUtcMs},
)
class ReminderExecutionEvents extends Table {
  TextColumn get eventId => text()();

  TextColumn get executionId => text().nullable()();

  TextColumn get opportunityKey => text()();

  TextColumn get eventType => text()();

  IntColumn get occurredAtUtcMs => integer()();

  TextColumn get localDateKey => text().nullable()();

  TextColumn get windowId => text().nullable()();

  IntColumn get scheduledStartUtcMs => integer().nullable()();

  IntColumn get originalExpiryUtcMs => integer().nullable()();

  IntColumn get catchUpUntilUtcMs => integer().nullable()();

  IntColumn get evaluationAtUtcMs => integer().nullable()();

  TextColumn get outcomeCode => text().nullable()();

  TextColumn get reasonCode => text().nullable()();

  BoolColumn get opportunityExpired => boolean().nullable()();

  TextColumn get attemptReservationStatus => text().nullable()();

  IntColumn get attemptCount => integer().nullable()();

  IntColumn get eligiblePendingTaskCount => integer().nullable()();

  TextColumn get contentProviderId => text().nullable()();

  TextColumn get contentCategory => text().nullable()();

  IntColumn get durationMs => integer().nullable()();

  TextColumn get errorType => text().nullable()();

  @override
  Set<Column> get primaryKey => {eventId};
}
