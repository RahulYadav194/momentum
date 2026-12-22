import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart';
import 'package:momentum/features/reminders/application/reminder_execution_diagnostics.dart';
import 'package:momentum/features/reminders/data/drift_reminder_execution_diagnostic_store.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'persists ordered, correlated events without notification content',
    () async {
      final DateTime now = DateTime.utc(2026, 12, 6, 9, 6);
      final DriftReminderExecutionDiagnosticStore store =
          DriftReminderExecutionDiagnosticStore(database, now: () => now);
      final ReminderExecutionDiagnosticSession session =
          ReminderExecutionDiagnosticSession(
            store: store,
            executionId: 'execution-test',
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
            scheduledStartUtcMs: DateTime.utc(
              2026,
              12,
              6,
              9,
            ).millisecondsSinceEpoch,
            originalExpiryUtcMs: DateTime.utc(
              2026,
              12,
              6,
              9,
              15,
            ).millisecondsSinceEpoch,
            nowUtc: () => now,
          );

      await session.record(
        ReminderExecutionDiagnosticType.workerEntered,
        occurredAtUtc: now.subtract(const Duration(seconds: 2)),
      );
      await session.record(
        ReminderExecutionDiagnosticType.platformAccepted,
        occurredAtUtc: now,
        outcomeCode: 'accepted_by_platform',
        eligiblePendingTaskCount: 2,
        contentProviderId: 'rule_based_v1',
        contentCategory: 'taskCount',
      );

      final List<ReminderExecutionDiagnosticEvent> events = await store
          .getForOpportunity(
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
          );

      expect(events, hasLength(2));
      expect(events.first.type, ReminderExecutionDiagnosticType.workerEntered);
      expect(
        events.last.type,
        ReminderExecutionDiagnosticType.platformAccepted,
      );
      expect(events.map((event) => event.executionId).toSet(), <String?>{
        'execution-test',
      });
      expect(events.map((event) => event.opportunityKey).toSet(), <String>{
        'momentum.reminder.2026-12-06.morning_overview',
      });
      expect(events.last.occurredAtUtc.isUtc, isTrue);
      expect(events.last.eligiblePendingTaskCount, 2);
      expect(
        events.map((event) => event.toJson()).toString(),
        isNot(contains('body')),
      );
      expect(
        events.map((event) => event.toJson()).toString(),
        isNot(contains('Private task title')),
      );
    },
  );

  test('removes events outside the 30-day retention window', () async {
    final DateTime now = DateTime.utc(2026, 12, 6, 9, 6);
    final DriftReminderExecutionDiagnosticStore store =
        DriftReminderExecutionDiagnosticStore(database, now: () => now);

    await store.record(
      ReminderExecutionDiagnosticEvent(
        eventId: 'old-event',
        type: ReminderExecutionDiagnosticType.workerEntered,
        opportunityKey: 'momentum.reminder.2026-11-01.morning_overview',
        occurredAtUtc: now.subtract(const Duration(days: 31)),
        localDateKey: '2026-11-01',
        windowId: 'morning_overview',
      ),
    );
    await store.record(
      ReminderExecutionDiagnosticEvent(
        eventId: 'recent-event',
        type: ReminderExecutionDiagnosticType.workerEntered,
        opportunityKey: 'momentum.reminder.2026-12-06.morning_overview',
        occurredAtUtc: now,
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
      ),
    );

    expect(
      await store.getForOpportunity(
        localDateKey: '2026-11-01',
        windowId: 'morning_overview',
      ),
      isEmpty,
    );
    expect(
      await store.getForOpportunity(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
      ),
      hasLength(1),
    );
  });
}
