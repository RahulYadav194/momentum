import 'package:drift/drift.dart';

class ReminderWindowPreferences extends Table {
  TextColumn get windowId => text()();

  BoolColumn get enabled => boolean()();

  IntColumn get localMinuteOfDay => integer()();

  IntColumn get updatedAtUtcMs => integer()();

  @override
  Set<Column> get primaryKey => {windowId};

  @override
  List<String> get customConstraints => const <String>[
    "CHECK (window_id IN ('morning_overview', 'afternoon_progress', 'evening_progress', 'day_wrap_up'))",
    'CHECK (local_minute_of_day BETWEEN 0 AND 1439)',
    'UNIQUE (local_minute_of_day)',
  ];
}
