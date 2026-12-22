import 'package:drift/drift.dart';
import 'package:momentum/core/database/app_database.dart' as db;

import '../application/reminder_execution_diagnostics.dart';

class DriftReminderExecutionDiagnosticStore
    implements ReminderExecutionDiagnosticStore {
  DriftReminderExecutionDiagnosticStore(
    this._database, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const int maximumEventCount = 500;
  static const Duration retention = Duration(days: 30);

  final db.AppDatabase _database;
  final DateTime Function() _now;

  @override
  Future<void> record(ReminderExecutionDiagnosticEvent event) async {
    await _database.transaction(() async {
      await _database
          .into(_database.reminderExecutionEvents)
          .insert(_toCompanion(event));

      final int cutoffUtcMs = _now()
          .toUtc()
          .subtract(retention)
          .millisecondsSinceEpoch;
      await _database.customStatement(
        'DELETE FROM reminder_execution_events '
        'WHERE occurred_at_utc_ms < ?',
        <Object>[cutoffUtcMs],
      );
      await _database.customStatement(
        'DELETE FROM reminder_execution_events '
        'WHERE event_id NOT IN ('
        'SELECT event_id FROM reminder_execution_events '
        'ORDER BY occurred_at_utc_ms DESC, event_id DESC LIMIT ?'
        ')',
        <Object>[maximumEventCount],
      );
    });
  }

  @override
  Future<List<ReminderExecutionDiagnosticEvent>> getForOpportunity({
    required String localDateKey,
    required String windowId,
    int limit = 100,
  }) async {
    final int boundedLimit = limit.clamp(1, maximumEventCount);
    final List<db.ReminderExecutionEvent> rows =
        await (_database.select(_database.reminderExecutionEvents)
              ..where(
                (event) =>
                    event.localDateKey.equals(localDateKey) &
                    event.windowId.equals(windowId),
              )
              ..orderBy([
                (event) => OrderingTerm.desc(event.occurredAtUtcMs),
                (event) => OrderingTerm.desc(event.eventId),
              ])
              ..limit(boundedLimit))
            .get();
    return rows.reversed.map(_fromRow).toList(growable: false);
  }

  db.ReminderExecutionEventsCompanion _toCompanion(
    ReminderExecutionDiagnosticEvent event,
  ) => db.ReminderExecutionEventsCompanion.insert(
    eventId: event.eventId,
    executionId: Value<String?>(event.executionId),
    opportunityKey: event.opportunityKey,
    eventType: event.type.name,
    occurredAtUtcMs: event.occurredAtUtc.millisecondsSinceEpoch,
    localDateKey: Value<String?>(event.localDateKey),
    windowId: Value<String?>(event.windowId),
    scheduledStartUtcMs: Value<int?>(event.scheduledStartUtcMs),
    originalExpiryUtcMs: Value<int?>(event.originalExpiryUtcMs),
    catchUpUntilUtcMs: Value<int?>(event.catchUpUntilUtcMs),
    evaluationAtUtcMs: Value<int?>(event.evaluationAtUtcMs),
    outcomeCode: Value<String?>(event.outcomeCode),
    reasonCode: Value<String?>(event.reasonCode),
    opportunityExpired: Value<bool?>(event.opportunityExpired),
    attemptReservationStatus: Value<String?>(event.attemptReservationStatus),
    attemptCount: Value<int?>(event.attemptCount),
    eligiblePendingTaskCount: Value<int?>(event.eligiblePendingTaskCount),
    contentProviderId: Value<String?>(event.contentProviderId),
    contentCategory: Value<String?>(event.contentCategory),
    durationMs: Value<int?>(event.durationMs),
    errorType: Value<String?>(event.errorType),
  );

  ReminderExecutionDiagnosticEvent _fromRow(db.ReminderExecutionEvent row) =>
      ReminderExecutionDiagnosticEvent(
        eventId: row.eventId,
        executionId: row.executionId,
        opportunityKey: row.opportunityKey,
        type: ReminderExecutionDiagnosticType.values.byName(row.eventType),
        occurredAtUtc: DateTime.fromMillisecondsSinceEpoch(
          row.occurredAtUtcMs,
          isUtc: true,
        ),
        localDateKey: row.localDateKey,
        windowId: row.windowId,
        scheduledStartUtcMs: row.scheduledStartUtcMs,
        originalExpiryUtcMs: row.originalExpiryUtcMs,
        catchUpUntilUtcMs: row.catchUpUntilUtcMs,
        evaluationAtUtcMs: row.evaluationAtUtcMs,
        outcomeCode: row.outcomeCode,
        reasonCode: row.reasonCode,
        opportunityExpired: row.opportunityExpired,
        attemptReservationStatus: row.attemptReservationStatus,
        attemptCount: row.attemptCount,
        eligiblePendingTaskCount: row.eligiblePendingTaskCount,
        contentProviderId: row.contentProviderId,
        contentCategory: row.contentCategory,
        durationMs: row.durationMs,
        errorType: row.errorType,
      );
}
