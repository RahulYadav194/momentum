import 'package:drift/drift.dart';

class ReminderPreferences extends Table {
  TextColumn get id => text()();

  BoolColumn get remindersEnabled =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get quietHoursEnabled =>
      boolean().withDefault(const Constant(true))();

  IntColumn get quietHoursStartMinute =>
      integer().withDefault(const Constant(1380))();

  IntColumn get quietHoursEndMinute =>
      integer().withDefault(const Constant(480))();

  IntColumn get updatedAtUtcMs => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const <String>[
    "CHECK (id = 'local')",
    'CHECK (quiet_hours_start_minute BETWEEN 0 AND 1439)',
    'CHECK (quiet_hours_end_minute BETWEEN 0 AND 1439)',
    'CHECK (quiet_hours_enabled = 0 OR quiet_hours_start_minute != quiet_hours_end_minute)',
  ];
}
