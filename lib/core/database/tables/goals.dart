import 'package:drift/drift.dart';

/// A goal's current completion state. Archiving is tracked separately.
enum GoalStatus { active, completed }

/// The `goals` table.
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get targetDate => dateTime().nullable()();
  TextColumn get status => text()
      .map(const EnumNameConverter<GoalStatus>(GoalStatus.values))
      .withDefault(Constant(GoalStatus.active.name))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
