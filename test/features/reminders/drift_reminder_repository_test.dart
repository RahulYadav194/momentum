import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart'
    hide ReminderCheckInRecord, Task;
import 'package:momentum/features/reminders/data/drift_reminder_repository.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_record.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';
import 'package:momentum/features/reminders/domain/reminder_preferences.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase database;
  late DriftReminderRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftReminderRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('fresh database uses approved reminder defaults', () async {
    final preferences = await repository.getPreferences();
    expect(preferences.remindersEnabled, isFalse);
    expect(preferences.quietHoursEnabled, isTrue);
    expect(preferences.quietHoursStartMinute, 1380);
    expect(preferences.quietHoursEndMinute, 480);

    final windows = await repository.getWindowPreferences();
    expect(
      windows
          .map(
            (window) => (
              window.id,
              window.localHour * 60 + window.localMinute,
              window.isEnabled,
            ),
          )
          .toList(),
      <(String, int, bool)>[
        ('morning_overview', 540, true),
        ('afternoon_progress', 840, true),
        ('evening_progress', 1080, true),
        ('day_wrap_up', 1320, true),
      ],
    );
  });

  test('returns one validated reminder settings snapshot', () async {
    await repository.setRemindersEnabled(true);
    final ReminderSettingsSnapshot snapshot = await repository
        .getSettingsSnapshot();
    expect(snapshot.preferences.remindersEnabled, isTrue);
    expect(snapshot.windows, hasLength(4));
    expect(
      snapshot.windows.map(
        (window) => window.localHour * 60 + window.localMinute,
      ),
      orderedEquals(<int>[540, 840, 1080, 1320]),
    );
  });

  test(
    'claim-and-record is atomic and existing duplicate remains authoritative',
    () async {
      final result = await repository.claimAndRecordDecision(
        localDateKey: '2026-10-25',
        windowId: 'morning_overview',
        windowMinuteOfDay: 540,
        evaluatedAtUtcMs: 1_798_000_000_000,
        decisionCode: ReminderDecisionReason.noPendingTasks,
      );
      expect(result.outcome, ReminderDecisionPersistenceOutcome.claimed);
      expect(result.record.state, ReminderCheckInState.suppressed);

      final duplicate = await repository.claimAndRecordDecision(
        localDateKey: '2026-10-25',
        windowId: 'morning_overview',
        windowMinuteOfDay: 540,
        evaluatedAtUtcMs: 1_798_000_001_000,
        decisionCode: ReminderDecisionReason.eligible,
      );
      expect(duplicate.outcome, ReminderDecisionPersistenceOutcome.duplicate);
      expect(duplicate.record.state, ReminderCheckInState.suppressed);
      expect(
        duplicate.record.decisionCode,
        ReminderDecisionReason.noPendingTasks,
      );
    },
  );

  test(
    'delivery claim remains valid through the persisted catch-up deadline',
    () async {
      final int expiry = DateTime.utc(
        2026,
        12,
        6,
        9,
        15,
      ).millisecondsSinceEpoch;
      final int catchUpUntil = DateTime.utc(
        2026,
        12,
        6,
        15,
      ).millisecondsSinceEpoch;
      final result = await repository.claimAndRecordDecision(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
        windowMinuteOfDay: 540,
        evaluatedAtUtcMs: DateTime.utc(
          2026,
          12,
          6,
          9,
          20,
        ).millisecondsSinceEpoch,
        opportunityExpiryUtcMs: expiry,
        catchUpUntilUtcMs: catchUpUntil,
        decisionCode: ReminderDecisionReason.eligible,
      );

      final ReminderCheckInRecord? submitting = await repository
          .claimDeliveryAttempt(
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
            attemptedAtUtcMs: DateTime.utc(
              2026,
              12,
              6,
              9,
              30,
            ).millisecondsSinceEpoch,
          );

      expect(result.record.opportunityExpiryUtcMs, expiry);
      expect(result.record.catchUpUntilUtcMs, catchUpUntil);
      expect(submitting?.state, ReminderCheckInState.submitting);
    },
  );

  test('claim-and-record recovers and locks one provisional record', () async {
    await repository.claimCheckInOpportunity(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      windowMinuteOfDay: 540,
      evaluatedAtUtcMs: 1_798_000_000_000,
    );

    final results =
        await Future.wait(<Future<ReminderDecisionPersistenceResult>>[
          repository.claimAndRecordDecision(
            localDateKey: '2026-10-25',
            windowId: 'morning_overview',
            windowMinuteOfDay: 540,
            evaluatedAtUtcMs: 1_798_000_000_100,
            decisionCode: ReminderDecisionReason.eligible,
          ),
          repository.claimAndRecordDecision(
            localDateKey: '2026-10-25',
            windowId: 'morning_overview',
            windowMinuteOfDay: 540,
            evaluatedAtUtcMs: 1_798_000_000_200,
            decisionCode: ReminderDecisionReason.noPendingTasks,
          ),
        ]);

    expect(
      results.where(
        (result) =>
            result.outcome ==
            ReminderDecisionPersistenceOutcome.recoveredProvisional,
      ),
      hasLength(1),
    );
    final authoritative = await repository.getCheckInRecord(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
    );
    expect(authoritative, isNotNull);
    expect(
      authoritative!.state,
      isIn(<ReminderCheckInState>[
        ReminderCheckInState.ready,
        ReminderCheckInState.suppressed,
      ]),
    );
  });

  test(
    'independent database connections serialize concurrent claims',
    () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'momentum-reminder-ledger-',
      );
      final File file = File(p.join(directory.path, 'momentum.sqlite'));
      final AppDatabase firstDatabase = AppDatabase(
        NativeDatabase(
          file,
          setup: (database) => database.execute('PRAGMA busy_timeout = 5000'),
        ),
      );
      AppDatabase? secondDatabase;
      try {
        final DriftReminderRepository firstRepository = DriftReminderRepository(
          firstDatabase,
        );
        await firstRepository.getPreferences();
        secondDatabase = AppDatabase(
          NativeDatabase(
            file,
            setup: (database) => database.execute('PRAGMA busy_timeout = 5000'),
          ),
        );
        final DriftReminderRepository secondRepository =
            DriftReminderRepository(secondDatabase);

        final List<ReminderDecisionPersistenceResult> results =
            await Future.wait(<Future<ReminderDecisionPersistenceResult>>[
              firstRepository.claimAndRecordDecision(
                localDateKey: '2026-10-25',
                windowId: 'morning_overview',
                windowMinuteOfDay: 540,
                evaluatedAtUtcMs: 1_798_000_000_000,
                decisionCode: ReminderDecisionReason.eligible,
              ),
              secondRepository.claimAndRecordDecision(
                localDateKey: '2026-10-25',
                windowId: 'morning_overview',
                windowMinuteOfDay: 540,
                evaluatedAtUtcMs: 1_798_000_000_100,
                decisionCode: ReminderDecisionReason.noPendingTasks,
              ),
            ]);

        expect(
          results.where(
            (ReminderDecisionPersistenceResult result) =>
                result.outcome == ReminderDecisionPersistenceOutcome.claimed,
          ),
          hasLength(1),
        );
        expect(
          results.where(
            (ReminderDecisionPersistenceResult result) =>
                result.outcome == ReminderDecisionPersistenceOutcome.duplicate,
          ),
          hasLength(1),
        );
        final ReminderCheckInRecord? authoritative = await firstRepository
            .getCheckInRecord(
              localDateKey: '2026-10-25',
              windowId: 'morning_overview',
            );
        expect(authoritative, isNotNull);
        expect(
          authoritative!.decisionCode,
          isIn(<ReminderDecisionReason>[
            ReminderDecisionReason.eligible,
            ReminderDecisionReason.noPendingTasks,
          ]),
        );
      } finally {
        try {
          await firstDatabase.close();
        } finally {
          try {
            await secondDatabase?.close();
          } finally {
            await directory.delete(recursive: true);
          }
        }
      }
    },
  );

  test(
    'independent database connections allow only one delivery claim',
    () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'momentum-reminder-delivery-',
      );
      final File file = File(p.join(directory.path, 'momentum.sqlite'));
      final AppDatabase firstDatabase = AppDatabase(
        NativeDatabase(
          file,
          setup: (database) => database.execute('PRAGMA busy_timeout = 5000'),
        ),
      );
      AppDatabase? secondDatabase;
      try {
        final DriftReminderRepository firstRepository = DriftReminderRepository(
          firstDatabase,
        );
        await firstRepository.getPreferences();
        await firstRepository.claimAndRecordDecision(
          localDateKey: '2026-10-25',
          windowId: 'morning_overview',
          windowMinuteOfDay: 540,
          evaluatedAtUtcMs: 1_798_000_000_000,
          opportunityExpiryUtcMs: 1_798_000_000_900,
          decisionCode: ReminderDecisionReason.eligible,
        );
        secondDatabase = AppDatabase(
          NativeDatabase(
            file,
            setup: (database) => database.execute('PRAGMA busy_timeout = 5000'),
          ),
        );
        final DriftReminderRepository secondRepository =
            DriftReminderRepository(secondDatabase);
        final int claimTime = 1_798_000_000_100;

        final List<ReminderCheckInRecord?> claims =
            await Future.wait(<Future<ReminderCheckInRecord?>>[
              firstRepository.claimDeliveryAttempt(
                localDateKey: '2026-10-25',
                windowId: 'morning_overview',
                attemptedAtUtcMs: claimTime,
              ),
              secondRepository.claimDeliveryAttempt(
                localDateKey: '2026-10-25',
                windowId: 'morning_overview',
                attemptedAtUtcMs: claimTime,
              ),
            ]);

        expect(claims.whereType<ReminderCheckInRecord>(), hasLength(1));
        expect(
          claims.where((ReminderCheckInRecord? record) => record == null),
          hasLength(1),
        );
        final ReminderCheckInRecord? persisted = await firstRepository
            .getCheckInRecord(
              localDateKey: '2026-10-25',
              windowId: 'morning_overview',
            );
        expect(persisted?.state, ReminderCheckInState.submitting);
        expect(persisted?.attemptCount, 1);
      } finally {
        try {
          await firstDatabase.close();
        } finally {
          try {
            await secondDatabase?.close();
          } finally {
            await directory.delete(recursive: true);
          }
        }
      }
    },
  );

  test(
    'validates preference changes without partially persisting them',
    () async {
      await repository.setRemindersEnabled(true);
      await expectLater(
        repository.setQuietHours(
          enabled: true,
          startMinute: 480,
          endMinute: 480,
        ),
        throwsArgumentError,
      );
      final preferences = await repository.getPreferences();
      expect(preferences.remindersEnabled, isTrue);
      expect(preferences.quietHoursStartMinute, 1380);
      expect(preferences.quietHoursEndMinute, 480);
    },
  );

  test(
    'accepts minute-of-day boundary values and rejects out-of-range values',
    () async {
      await repository.setQuietHours(
        enabled: true,
        startMinute: 0,
        endMinute: 1439,
      );
      await repository.updateWindowPreference(
        windowId: 'morning_overview',
        localMinuteOfDay: 0,
      );
      await repository.updateWindowPreference(
        windowId: 'afternoon_progress',
        localMinuteOfDay: 1439,
      );

      final preferences = await repository.getPreferences();
      expect(preferences.quietHoursStartMinute, 0);
      expect(preferences.quietHoursEndMinute, 1439);
      final windows = await repository.getWindowPreferences();
      expect(windows.first.localHour * 60 + windows.first.localMinute, 0);
      expect(windows[1].localHour * 60 + windows[1].localMinute, 1439);

      await expectLater(
        repository.setQuietHours(enabled: true, startMinute: -1, endMinute: 60),
        throwsRangeError,
      );
      await expectLater(
        repository.setQuietHours(
          enabled: true,
          startMinute: 60,
          endMinute: 1440,
        ),
        throwsRangeError,
      );
      await expectLater(
        repository.updateWindowPreference(
          windowId: 'morning_overview',
          localMinuteOfDay: -1,
        ),
        throwsRangeError,
      );
      await expectLater(
        repository.updateWindowPreference(
          windowId: 'morning_overview',
          localMinuteOfDay: 1440,
        ),
        throwsRangeError,
      );
    },
  );

  test('rejects invalid persisted preference values when read', () async {
    await database.customStatement('PRAGMA ignore_check_constraints = ON');
    await database.customStatement(
      "UPDATE reminder_preferences SET quiet_hours_start_minute = 1440 "
      "WHERE id = 'local'",
    );
    await expectLater(repository.getPreferences(), throwsRangeError);

    await database.customStatement(
      "UPDATE reminder_preferences SET quiet_hours_start_minute = 1380 "
      "WHERE id = 'local'",
    );
    await database.customStatement(
      "UPDATE reminder_window_preferences SET local_minute_of_day = 1440 "
      "WHERE window_id = 'morning_overview'",
    );
    await expectLater(repository.getWindowPreferences(), throwsRangeError);
  });

  test('prevents duplicate check-in claims atomically', () async {
    final results = await Future.wait(<Future<ReminderClaimResult>>[
      _claim(repository),
      _claim(repository),
    ]);

    expect(results.where((result) => result.claimed), hasLength(1));
    expect(results.where((result) => !result.claimed), hasLength(1));
    expect(results[0].record.localDateKey, '2026-10-25');
    expect(results[1].record.localDateKey, '2026-10-25');
  });

  test('persists suppression and does not allow it to be retried', () async {
    await _claim(repository);
    final suppressed = await repository.updateDecision(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      decisionCode: ReminderDecisionReason.noPendingTasks,
    );
    expect(suppressed.state, ReminderCheckInState.suppressed);
    expect(suppressed.decisionCode, ReminderDecisionReason.noPendingTasks);

    final duplicate = await _claim(repository);
    expect(duplicate.claimed, isFalse);
    expect(duplicate.record.state, ReminderCheckInState.suppressed);
    await expectLater(
      repository.recordAttempt(
        localDateKey: '2026-10-25',
        windowId: 'morning_overview',
        attemptedAtUtcMs: 1_798_000_000_000,
      ),
      throwsStateError,
    );
  });

  test('reads check-in state through a fresh repository instance', () async {
    await _claim(repository);
    final suppressed = await repository.updateDecision(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      decisionCode: ReminderDecisionReason.noPendingTasks,
    );
    final restartedRepository = DriftReminderRepository(database);

    expect(
      await restartedRepository.getCheckInRecord(
        localDateKey: '2026-10-25',
        windowId: 'morning_overview',
      ),
      suppressed,
    );
  });

  test(
    'records an accepted notification attempt separately from decision',
    () async {
      await _claim(repository);
      await repository.updateDecision(
        localDateKey: '2026-10-25',
        windowId: 'morning_overview',
        decisionCode: ReminderDecisionReason.eligible,
      );
      await repository.recordAttempt(
        localDateKey: '2026-10-25',
        windowId: 'morning_overview',
        attemptedAtUtcMs: 1_798_000_000_000,
      );
      final accepted = await repository.recordPlatformAcceptance(
        localDateKey: '2026-10-25',
        windowId: 'morning_overview',
        acceptedAtUtcMs: 1_798_000_000_100,
      );

      expect(accepted.decisionCode, ReminderDecisionReason.eligible);
      expect(accepted.state, ReminderCheckInState.acceptedByPlatform);
      expect(accepted.attemptCount, 1);
      expect(accepted.platformAcceptedAtUtcMs, 1_798_000_000_100);
      final duplicate = await _claim(repository);
      expect(duplicate.claimed, isFalse);
      expect(duplicate.record.state, ReminderCheckInState.acceptedByPlatform);
    },
  );

  test('failed platform attempt is not recorded as accepted', () async {
    await _claim(repository);
    await repository.updateDecision(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      decisionCode: ReminderDecisionReason.eligible,
    );
    await repository.recordAttempt(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      attemptedAtUtcMs: 1_798_000_000_000,
    );
    final failed = await repository.recordAttemptFailure(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      errorCode: 'platform_error',
      outcomeUnknown: false,
    );

    expect(failed.state, ReminderCheckInState.failed);
    expect(failed.platformAcceptedAtUtcMs, isNull);
    expect(failed.lastErrorCode, 'platform_error');
  });

  test('ambiguous platform outcome remains distinct from failure', () async {
    await _claim(repository);
    await repository.updateDecision(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      decisionCode: ReminderDecisionReason.eligible,
    );
    await repository.recordAttempt(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      attemptedAtUtcMs: 1_798_000_000_000,
    );
    final unknown = await repository.recordAttemptFailure(
      localDateKey: '2026-10-25',
      windowId: 'morning_overview',
      errorCode: 'outcome_unknown',
      outcomeUnknown: true,
    );

    expect(unknown.state, ReminderCheckInState.unknown);
    expect(unknown.platformAcceptedAtUtcMs, isNull);
    expect(unknown.attemptCount, 1);
    expect(unknown.lastErrorCode, 'outcome_unknown');
  });

  test(
    'changed window time does not reset that date-window deduplication',
    () async {
      await _claim(repository);
      await repository.updateWindowPreference(
        windowId: 'morning_overview',
        localMinuteOfDay: 570,
      );

      final duplicate = await _claim(repository, windowMinuteOfDay: 570);
      expect(duplicate.claimed, isFalse);
      expect(duplicate.record.windowMinuteOfDay, 540);
    },
  );

  test('window preferences reject duplicate local times', () async {
    await expectLater(
      repository.updateWindowPreference(
        windowId: 'morning_overview',
        localMinuteOfDay: 840,
      ),
      throwsArgumentError,
    );
    final windows = await repository.getWindowPreferences();
    expect(windows.first.localHour, 9);
    expect(windows.first.localMinute, 0);
  });
}

Future<ReminderClaimResult> _claim(
  DriftReminderRepository repository, {
  int windowMinuteOfDay = 540,
}) {
  return repository.claimCheckInOpportunity(
    localDateKey: '2026-10-25',
    windowId: 'morning_overview',
    windowMinuteOfDay: windowMinuteOfDay,
    evaluatedAtUtcMs: 1_798_000_000_000,
    opportunityExpiryUtcMs: 1_800_000_000_000,
  );
}
