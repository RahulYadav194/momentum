import 'package:drift/drift.dart';

class ReminderWorkAttempts extends Table {
  TextColumn get localDateKey => text()();

  TextColumn get windowId => text()();

  IntColumn get scheduledStartUtcMs => integer()();

  IntColumn get originalExpiryUtcMs => integer()();

  IntColumn get catchUpUntilUtcMs => integer().nullable()();

  IntColumn get attemptCount => integer()();

  TextColumn get opportunityState =>
      text().withDefault(const Constant('pending'))();

  TextColumn get coalescedIntoWindowId => text().nullable()();

  BoolColumn get inProgress => boolean()();

  IntColumn get ownerProcessId => integer().nullable()();

  IntColumn get leaseUntilUtcMs => integer().nullable()();

  IntColumn get updatedAtUtcMs => integer()();

  @override
  Set<Column> get primaryKey => {localDateKey, windowId};

  @override
  List<String> get customConstraints => const <String>[
    "CHECK (window_id IN ('morning_overview', 'afternoon_progress', 'evening_progress', 'day_wrap_up'))",
    'CHECK (scheduled_start_utc_ms < original_expiry_utc_ms)',
    'CHECK (catch_up_until_utc_ms IS NULL OR catch_up_until_utc_ms >= scheduled_start_utc_ms)',
    "CHECK (opportunity_state IN ('pending', 'eligible', 'claimed', 'submitting', 'platform_accepted', 'submission_failed', 'outcome_unknown', 'permanently_skipped', 'expired', 'superseded'))",
    "CHECK (coalesced_into_window_id IS NULL OR coalesced_into_window_id IN ('morning_overview', 'afternoon_progress', 'evening_progress', 'day_wrap_up'))",
    'CHECK (attempt_count BETWEEN 0 AND 3)',
    'CHECK ((in_progress = 0 AND owner_process_id IS NULL AND lease_until_utc_ms IS NULL) OR (in_progress = 1 AND owner_process_id IS NOT NULL AND lease_until_utc_ms IS NOT NULL))',
  ];
}
