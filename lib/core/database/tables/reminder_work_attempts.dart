import 'package:drift/drift.dart';

class ReminderWorkAttempts extends Table {
  TextColumn get localDateKey => text()();

  TextColumn get windowId => text()();

  IntColumn get scheduledStartUtcMs => integer()();

  IntColumn get originalExpiryUtcMs => integer()();

  IntColumn get attemptCount => integer()();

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
    'CHECK (attempt_count BETWEEN 0 AND 3)',
    'CHECK ((in_progress = 0 AND owner_process_id IS NULL AND lease_until_utc_ms IS NULL) OR (in_progress = 1 AND owner_process_id IS NOT NULL AND lease_until_utc_ms IS NOT NULL))',
  ];
}
