import 'package:drift/drift.dart';

@TableIndex(name: 'idx_reminder_check_in_records_state', columns: {#state})
class ReminderCheckInRecords extends Table {
  TextColumn get localDateKey => text()();

  TextColumn get windowId => text()();

  IntColumn get windowMinuteOfDay => integer()();

  IntColumn get evaluatedAtUtcMs => integer()();

  IntColumn get opportunityExpiryUtcMs => integer().nullable()();

  IntColumn get catchUpUntilUtcMs => integer().nullable()();

  TextColumn get decisionCode => text().nullable()();

  TextColumn get state => text()();

  IntColumn get attemptCount => integer()();

  IntColumn get lastAttemptAtUtcMs => integer().nullable()();

  IntColumn get platformAcceptedAtUtcMs => integer().nullable()();

  TextColumn get lastErrorCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {localDateKey, windowId};

  @override
  List<String> get customConstraints => const <String>[
    "CHECK (window_id IN ('morning_overview', 'afternoon_progress', 'evening_progress', 'day_wrap_up'))",
    'CHECK (window_minute_of_day BETWEEN 0 AND 1439)',
    "CHECK (state IN ('suppressed', 'ready', 'submitting', 'accepted_by_platform', 'failed', 'unknown', 'expired'))",
    "CHECK (decision_code IS NULL OR decision_code IN ('eligible', 'no_pending_tasks', 'window_disabled', 'already_notified', 'quiet_hours'))",
    'CHECK (attempt_count >= 0)',
    "CHECK (state <> 'accepted_by_platform' OR platform_accepted_at_utc_ms IS NOT NULL)",
    "CHECK (platform_accepted_at_utc_ms IS NULL OR state = 'accepted_by_platform')",
    "CHECK (state <> 'accepted_by_platform' OR (attempt_count > 0 AND last_attempt_at_utc_ms IS NOT NULL))",
    "CHECK (decision_code IS NOT NULL OR state IN ('ready', 'expired'))",
    "CHECK (state <> 'suppressed' OR (decision_code IS NOT NULL AND decision_code <> 'eligible'))",
    "CHECK (state NOT IN ('submitting', 'accepted_by_platform', 'failed', 'unknown') OR decision_code = 'eligible')",
  ];
}
