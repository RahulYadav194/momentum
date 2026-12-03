import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tables/goal_history_events.dart';
import 'tables/goals.dart';
import 'tables/task_history_events.dart';
import 'tables/tasks.dart';

part 'app_database.g.dart';

/// The application database.
///
/// Uses Drift on top of SQLite. The production connection is created through
/// [driftDatabase], which applies the Android-specific workaround for opening
/// sqlite3 on older Android versions. Tests can inject an in-memory
/// [QueryExecutor] through the constructor.
@DriftDatabase(tables: [Goals, Tasks, GoalHistoryEvents, TaskHistoryEvents])
class AppDatabase extends _$AppDatabase {
  /// Creates a database backed by [executor].
  ///
  /// When [executor] is omitted, a production connection is created through
  /// [driftDatabase]. Pass [NativeDatabase.memory] (from
  /// `package:drift/native.dart`) in tests for an isolated in-memory database.
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'momentum'));

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // Create every table on a fresh database.
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    // Existing installations are upgraded here in version order.
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(tasks, tasks.plannedDate);
        await m.addColumn(tasks, tasks.deletedAt);
        await m.createTable(taskHistoryEvents);
      }
      if (from < 3) {
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_task_history_events_task_id ON task_history_events(task_id);',
        );
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_task_history_events_occurred_at ON task_history_events(occurred_at);',
        );
      }
      if (from < 4) {
        // A pending task without completion history is indistinguishable from
        // one reopened before history existed, so leave it unchanged.
        await m.database.customStatement('''
          UPDATE tasks
          SET completed_at = COALESCE(
            (
              SELECT MIN(occurred_at)
              FROM task_history_events
              WHERE task_id = tasks.id AND event_type = 'completed'
            ),
            updated_at
          )
          WHERE completed_at IS NULL
            AND (
              status = 'completed'
              OR EXISTS (
                SELECT 1
                FROM task_history_events
                WHERE task_id = tasks.id AND event_type = 'completed'
              )
            )
        ''');
      }
      if (from < 5) {
        await m.addColumn(tasks, tasks.archivedAt);
      }
      if (from < 6) {
        await m.createTable(goals);
        await m.createTable(goalHistoryEvents);
        await m.addColumn(tasks, tasks.goalId);
        if (from >= 2) {
          await m.addColumn(
            taskHistoryEvents,
            taskHistoryEvents.previousGoalId,
          );
          await m.addColumn(taskHistoryEvents, taskHistoryEvents.newGoalId);
        }
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_tasks_goal_id ON tasks(goal_id);',
        );
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_goal_history_events_goal_id ON goal_history_events(goal_id);',
        );
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_goal_history_events_occurred_at ON goal_history_events(occurred_at);',
        );
      }
    },
  );
}

/// Provides the application database to the widget tree.
///
/// The database is created lazily and closed when the provider is disposed,
/// so a single instance is shared across the app and never leaked.
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((
  Ref ref,
) {
  final AppDatabase database = AppDatabase();
  ref.onDispose(() => database.close());
  return database;
});
