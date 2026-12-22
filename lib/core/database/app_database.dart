import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tables/goal_history_events.dart';
import 'tables/goals.dart';
import 'tables/reminder_check_in_records.dart';
import 'tables/reminder_execution_events.dart';
import 'tables/reminder_preferences.dart';
import 'tables/reminder_window_preferences.dart';
import 'tables/reminder_work_attempts.dart';
import 'tables/task_history_events.dart';
import 'tables/tasks.dart';

part 'app_database.g.dart';

/// The application database.
///
/// Uses Drift on top of SQLite. The production connection is created through
/// [driftDatabase], which applies the Android-specific workaround for opening
/// sqlite3 on older Android versions. Tests can inject an in-memory
/// [QueryExecutor] through the constructor. A WorkManager Flutter engine opens
/// an independent connection to the same named database file; Drift's
/// cross-isolate connection registry is intentionally not used across engines.
@DriftDatabase(
  tables: [
    Goals,
    Tasks,
    GoalHistoryEvents,
    TaskHistoryEvents,
    ReminderPreferences,
    ReminderWindowPreferences,
    ReminderCheckInRecords,
    ReminderWorkAttempts,
    ReminderExecutionEvents,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Creates a database backed by [executor].
  ///
  /// When [executor] is omitted, a production connection is created through
  /// [driftDatabase]. Pass [NativeDatabase.memory] (from
  /// `package:drift/native.dart`) in tests for an isolated in-memory database.
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'momentum',
              native: DriftNativeOptions(
                shareAcrossIsolates: false,
                setup: (database) {
                  database.execute('PRAGMA journal_mode = WAL');
                  database.execute('PRAGMA busy_timeout = 5000');
                },
              ),
            ),
      );

  @override
  int get schemaVersion => 13;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // Create every table on a fresh database.
    onCreate: (Migrator m) async {
      await m.createAll();
      await _seedReminderDefaults();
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
      if (from < 7) {
        await m.createTable(reminderPreferences);
        await m.createTable(reminderWindowPreferences);
        await m.createTable(reminderCheckInRecords);
        await m.database.customStatement(
          'CREATE INDEX IF NOT EXISTS idx_reminder_check_in_records_state ON reminder_check_in_records(state);',
        );
        await _seedReminderDefaults();
      }
      if (from == 7) {
        await _migrateAcceptedReminderState(m);
      }
      if (from < 9) {
        final int existingAttemptTables = await m.database
            .customSelect(
              "SELECT COUNT(*) AS table_count FROM sqlite_master "
              "WHERE type = 'table' AND name = 'reminder_work_attempts'",
            )
            .map((row) => row.read<int>('table_count'))
            .getSingle();
        if (existingAttemptTables != 0) {
          throw StateError(
            'Cannot apply the reminder-work migration because an '
            'unversioned attempt table already exists.',
          );
        }
        await m.createTable(reminderWorkAttempts);
      }
      if (from >= 7 && from < 10) {
        await m.addColumn(
          reminderCheckInRecords,
          reminderCheckInRecords.opportunityExpiryUtcMs,
        );
      }
      if (from < 11) {
        await m.createTable(reminderExecutionEvents);
      }
      if (from >= 9 && from < 12) {
        await _addColumnIfMissing(
          m,
          tableName: 'reminder_work_attempts',
          columnName: 'catch_up_until_utc_ms',
          addColumn: () => m.addColumn(
            reminderWorkAttempts,
            reminderWorkAttempts.catchUpUntilUtcMs,
          ),
        );
        await _addColumnIfMissing(
          m,
          tableName: 'reminder_work_attempts',
          columnName: 'opportunity_state',
          addColumn: () => m.addColumn(
            reminderWorkAttempts,
            reminderWorkAttempts.opportunityState,
          ),
        );
        await _addColumnIfMissing(
          m,
          tableName: 'reminder_work_attempts',
          columnName: 'coalesced_into_window_id',
          addColumn: () => m.addColumn(
            reminderWorkAttempts,
            reminderWorkAttempts.coalescedIntoWindowId,
          ),
        );
      }
      if (from >= 7 && from < 12) {
        await _addColumnIfMissing(
          m,
          tableName: 'reminder_check_in_records',
          columnName: 'catch_up_until_utc_ms',
          addColumn: () => m.addColumn(
            reminderCheckInRecords,
            reminderCheckInRecords.catchUpUntilUtcMs,
          ),
        );
      }
      if (from >= 11 && from < 13) {
        await _addColumnIfMissing(
          m,
          tableName: 'reminder_execution_events',
          columnName: 'catch_up_until_utc_ms',
          addColumn: () => m.addColumn(
            reminderExecutionEvents,
            reminderExecutionEvents.catchUpUntilUtcMs,
          ),
        );
      }
    },
  );

  Future<void> _migrateAcceptedReminderState(Migrator m) async {
    await m.database.transaction(() async {
      final int invalidAcceptedRecords = await m.database
          .customSelect('''
          SELECT COUNT(*) AS invalid_count
          FROM reminder_check_in_records
          WHERE state = 'accepted_by_platform'
            AND (
              attempt_count <= 0
              OR last_attempt_at_utc_ms IS NULL
              OR platform_accepted_at_utc_ms IS NULL
            )
          ''')
          .map((row) => row.read<int>('invalid_count'))
          .getSingle();
      if (invalidAcceptedRecords != 0) {
        throw StateError(
          'Cannot apply the reminder-state migration: '
          '$invalidAcceptedRecords accepted records lack an attempt. '
          'No reminder records were changed.',
        );
      }

      await m.database.customStatement('''
      CREATE TABLE reminder_check_in_records_v8 (
        local_date_key TEXT NOT NULL,
        window_id TEXT NOT NULL,
        window_minute_of_day INTEGER NOT NULL,
        evaluated_at_utc_ms INTEGER NOT NULL,
        decision_code TEXT,
        state TEXT NOT NULL,
        attempt_count INTEGER NOT NULL,
        last_attempt_at_utc_ms INTEGER,
        platform_accepted_at_utc_ms INTEGER,
        last_error_code TEXT,
        PRIMARY KEY (local_date_key, window_id),
        CHECK (window_id IN (
          'morning_overview',
          'afternoon_progress',
          'evening_progress',
          'day_wrap_up'
        )),
        CHECK (window_minute_of_day BETWEEN 0 AND 1439),
        CHECK (state IN (
          'suppressed',
          'ready',
          'submitting',
          'accepted_by_platform',
          'failed',
          'unknown',
          'expired'
        )),
        CHECK (decision_code IS NULL OR decision_code IN (
          'eligible',
          'no_pending_tasks',
          'window_disabled',
          'already_notified',
          'quiet_hours'
        )),
        CHECK (attempt_count >= 0),
        CHECK (
          state <> 'accepted_by_platform'
          OR platform_accepted_at_utc_ms IS NOT NULL
        ),
        CHECK (
          platform_accepted_at_utc_ms IS NULL
          OR state = 'accepted_by_platform'
        ),
        CHECK (
          state <> 'accepted_by_platform'
          OR (attempt_count > 0 AND last_attempt_at_utc_ms IS NOT NULL)
        ),
        CHECK (decision_code IS NOT NULL OR state IN ('ready', 'expired')),
        CHECK (
          state <> 'suppressed'
          OR (decision_code IS NOT NULL AND decision_code <> 'eligible')
        ),
        CHECK (
          state NOT IN (
            'submitting',
            'accepted_by_platform',
            'failed',
            'unknown'
          )
          OR decision_code = 'eligible'
        )
      )
      ''');
      await m.database.customStatement('''
      INSERT INTO reminder_check_in_records_v8 (
        local_date_key,
        window_id,
        window_minute_of_day,
        evaluated_at_utc_ms,
        decision_code,
        state,
        attempt_count,
        last_attempt_at_utc_ms,
        platform_accepted_at_utc_ms,
        last_error_code
      )
      SELECT
        local_date_key,
        window_id,
        window_minute_of_day,
        evaluated_at_utc_ms,
        decision_code,
        state,
        attempt_count,
        last_attempt_at_utc_ms,
        platform_accepted_at_utc_ms,
        last_error_code
      FROM reminder_check_in_records
      ''');
      await m.database.customStatement('DROP TABLE reminder_check_in_records');
      await m.database.customStatement(
        'ALTER TABLE reminder_check_in_records_v8 '
        'RENAME TO reminder_check_in_records',
      );
      await m.database.customStatement(
        'CREATE INDEX IF NOT EXISTS idx_reminder_check_in_records_state '
        'ON reminder_check_in_records(state)',
      );
    });
  }

  Future<void> _addColumnIfMissing(
    Migrator migrator, {
    required String tableName,
    required String columnName,
    required Future<void> Function() addColumn,
  }) async {
    final List<QueryRow> columns = await migrator.database
        .customSelect('PRAGMA table_info("$tableName")')
        .get();
    if (columns.any((QueryRow row) => row.read<String>('name') == columnName)) {
      return;
    }
    await addColumn();
  }

  Future<void> _seedReminderDefaults() async {
    final int updatedAtUtcMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await into(reminderPreferences).insert(
      ReminderPreferencesCompanion.insert(
        id: 'local',
        remindersEnabled: const Value(false),
        quietHoursEnabled: const Value(true),
        quietHoursStartMinute: const Value(1380),
        quietHoursEndMinute: const Value(480),
        updatedAtUtcMs: updatedAtUtcMs,
      ),
    );

    const List<(String, int)> defaultWindows = <(String, int)>[
      ('morning_overview', 540),
      ('afternoon_progress', 840),
      ('evening_progress', 1080),
      ('day_wrap_up', 1320),
    ];
    for (final (String windowId, int minuteOfDay) in defaultWindows) {
      await into(reminderWindowPreferences).insert(
        ReminderWindowPreferencesCompanion.insert(
          windowId: windowId,
          enabled: true,
          localMinuteOfDay: minuteOfDay,
          updatedAtUtcMs: updatedAtUtcMs,
        ),
      );
    }
  }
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
