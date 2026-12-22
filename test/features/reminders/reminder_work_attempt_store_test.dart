import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart';
import 'package:momentum/features/reminders/application/reminder_work_attempts.dart';
import 'package:momentum/features/reminders/data/drift_reminder_work_attempt_store.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
    'window changes replace a target only before execution starts',
    () async {
      final AppDatabase database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final DriftReminderWorkAttemptStore store = DriftReminderWorkAttemptStore(
        database,
      );
      final ReminderWorkAttemptTarget original = await _prepare(store);
      final ReminderWorkAttemptTarget replaced = await store.prepareTarget(
        localDateKey: original.localDateKey,
        windowId: original.windowId,
        scheduledStartUtcMs: _utc(9, 10),
        originalExpiryUtcMs: _utc(9, 25),
        nowUtcMs: _utc(8, 55),
      );
      expect(replaced.scheduledStartUtcMs, _utc(9, 10));

      final ReminderWorkAttemptReservation reserved = await store
          .reserveExecution(target: replaced, nowUtcMs: _utc(9, 11));
      expect(reserved.status, ReminderWorkAttemptReservationStatus.reserved);
      await store.finishExecution(target: replaced, nowUtcMs: _utc(9, 11));

      final ReminderWorkAttemptTarget retained = await store.prepareTarget(
        localDateKey: replaced.localDateKey,
        windowId: replaced.windowId,
        scheduledStartUtcMs: _utc(9, 20),
        originalExpiryUtcMs: _utc(9, 35),
        nowUtcMs: _utc(9, 12),
      );
      expect(retained.scheduledStartUtcMs, _utc(9, 10));
      expect(retained.originalExpiryUtcMs, _utc(9, 25));
      expect(
        (await store.reserveExecution(
          target: retained,
          nowUtcMs: _utc(9, 25),
        )).status,
        ReminderWorkAttemptReservationStatus.expired,
      );
    },
  );

  test('concurrent duplicate reservations consume one execution', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final DriftReminderWorkAttemptStore store = DriftReminderWorkAttemptStore(
      database,
    );
    final ReminderWorkAttemptTarget target = await _prepare(store);

    final List<ReminderWorkAttemptReservation> reservations =
        await Future.wait(<Future<ReminderWorkAttemptReservation>>[
          store.reserveExecution(target: target, nowUtcMs: _utc(9, 5)),
          store.reserveExecution(target: target, nowUtcMs: _utc(9, 5)),
        ]);

    expect(
      reservations.map((reservation) => reservation.status),
      unorderedEquals(<ReminderWorkAttemptReservationStatus>[
        ReminderWorkAttemptReservationStatus.reserved,
        ReminderWorkAttemptReservationStatus.alreadyInProgress,
      ]),
    );
    expect(
      (await database.select(database.reminderWorkAttempts).get())
          .single
          .attemptCount,
      1,
    );
  });

  test(
    'late reservation atomically supersedes missed same-day windows',
    () async {
      final AppDatabase database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final DriftReminderWorkAttemptStore store = DriftReminderWorkAttemptStore(
        database,
      );
      final int morningStart = _utc(9, 0);
      final int afternoonStart = _utc(14, 0);
      final ReminderWorkAttemptTarget morning = await store.prepareTarget(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
        scheduledStartUtcMs: morningStart,
        originalExpiryUtcMs: _utc(9, 15),
        catchUpUntilUtcMs: _utc(15, 0),
        nowUtcMs: _utc(8, 0),
      );
      final ReminderWorkAttemptTarget afternoon = await store.prepareTarget(
        localDateKey: '2026-12-06',
        windowId: 'afternoon_progress',
        scheduledStartUtcMs: afternoonStart,
        originalExpiryUtcMs: _utc(14, 15),
        catchUpUntilUtcMs: _utc(20, 0),
        nowUtcMs: _utc(8, 0),
      );

      final ReminderWorkAttemptReservation reservation = await store
          .reserveExecution(target: morning, nowUtcMs: _utc(14, 20));

      expect(reservation.status, ReminderWorkAttemptReservationStatus.reserved);
      expect(
        reservation.coalescedOpportunities.map((value) => value.windowId),
        <String>['afternoon_progress'],
      );
      expect(
        reservation.coalescedOpportunities.single.catchUpUntilUtcMs,
        _utc(20, 0),
      );
      expect(
        await store.getOpportunityState(
          localDateKey: '2026-12-06',
          windowId: 'afternoon_progress',
        ),
        ReminderOpportunityState.superseded,
      );
      final ReminderWorkAttemptReservation duplicate = await store
          .reserveExecution(target: afternoon, nowUtcMs: _utc(14, 21));
      expect(duplicate.status, ReminderWorkAttemptReservationStatus.coalesced);
      expect(duplicate.coalescedIntoWindowId, 'morning_overview');
    },
  );

  test(
    'concurrent late workers can claim only one coalesced batch owner',
    () async {
      final AppDatabase database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final DriftReminderWorkAttemptStore store = DriftReminderWorkAttemptStore(
        database,
      );
      final ReminderWorkAttemptTarget morning = await store.prepareTarget(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
        scheduledStartUtcMs: _utc(9, 0),
        originalExpiryUtcMs: _utc(9, 15),
        catchUpUntilUtcMs: _utc(15, 0),
        nowUtcMs: _utc(8, 0),
      );
      final ReminderWorkAttemptTarget afternoon = await store.prepareTarget(
        localDateKey: '2026-12-06',
        windowId: 'afternoon_progress',
        scheduledStartUtcMs: _utc(10, 0),
        originalExpiryUtcMs: _utc(10, 15),
        catchUpUntilUtcMs: _utc(15, 0),
        nowUtcMs: _utc(8, 0),
      );

      final List<ReminderWorkAttemptReservation> reservations =
          await Future.wait(<Future<ReminderWorkAttemptReservation>>[
            store.reserveExecution(target: morning, nowUtcMs: _utc(12, 0)),
            store.reserveExecution(target: afternoon, nowUtcMs: _utc(12, 0)),
          ]);

      expect(
        reservations.map((value) => value.status),
        unorderedEquals(<ReminderWorkAttemptReservationStatus>[
          ReminderWorkAttemptReservationStatus.reserved,
          ReminderWorkAttemptReservationStatus.coalesced,
        ]),
      );
      final int primaryIndex = reservations.indexWhere(
        (value) =>
            value.status == ReminderWorkAttemptReservationStatus.reserved,
      );
      final String primaryWindowId = primaryIndex == 0
          ? 'morning_overview'
          : 'afternoon_progress';
      final String siblingWindowId = primaryIndex == 0
          ? 'afternoon_progress'
          : 'morning_overview';
      expect(
        reservations[1 - primaryIndex].coalescedIntoWindowId,
        primaryWindowId,
      );
      expect(
        await store.getOpportunityState(
          localDateKey: '2026-12-06',
          windowId: primaryWindowId,
        ),
        ReminderOpportunityState.claimed,
      );
      expect(
        await store.getOpportunityState(
          localDateKey: '2026-12-06',
          windowId: siblingWindowId,
        ),
        ReminderOpportunityState.superseded,
      );
      final List<ReminderWorkAttempt> attempts = await database
          .select(database.reminderWorkAttempts)
          .get();
      expect(
        attempts
            .singleWhere((value) => value.windowId == primaryWindowId)
            .attemptCount,
        1,
      );
      expect(
        attempts
            .singleWhere((value) => value.windowId == siblingWindowId)
            .attemptCount,
        0,
      );
    },
  );

  test(
    'attempt count survives a database close and process recreation',
    () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'momentum-reminder-attempts-',
      );
      final File file = File(p.join(directory.path, 'momentum.sqlite'));
      AppDatabase? database;
      try {
        database = AppDatabase(NativeDatabase(file));
        final DriftReminderWorkAttemptStore firstStore =
            DriftReminderWorkAttemptStore(
              database,
              processIdProvider: () => 101,
            );
        final ReminderWorkAttemptTarget firstTarget = await _prepare(
          firstStore,
          catchUpUntilUtcMs: _utc(15, 0),
        );
        expect(
          (await firstStore.reserveExecution(
            target: firstTarget,
            nowUtcMs: _utc(9, 0),
          )).attemptCount,
          1,
        );
        await database.close();
        database = null;

        database = AppDatabase(NativeDatabase(file));
        final DriftReminderWorkAttemptStore recreatedStore =
            DriftReminderWorkAttemptStore(
              database,
              processIdProvider: () => 202,
            );
        final ReminderWorkAttemptTarget persistedTarget = await recreatedStore
            .prepareTarget(
              localDateKey: '2026-12-06',
              windowId: 'morning_overview',
              scheduledStartUtcMs: _utc(9, 0),
              originalExpiryUtcMs: _utc(9, 15),
              catchUpUntilUtcMs: _utc(15, 0),
              nowUtcMs: _utc(9, 6),
            );
        expect(persistedTarget.originalExpiryUtcMs, _utc(9, 15));
        expect(persistedTarget.catchUpUntilUtcMs, _utc(15, 0));
        expect(
          await recreatedStore.getOpportunityState(
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
          ),
          ReminderOpportunityState.claimed,
        );
        expect(
          (await recreatedStore.reserveExecution(
            target: persistedTarget,
            nowUtcMs: _utc(9, 12),
          )).attemptCount,
          2,
        );
      } finally {
        await database?.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test('a different process cannot steal an active lease', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final DriftReminderWorkAttemptStore processA =
        DriftReminderWorkAttemptStore(database, processIdProvider: () => 101);
    final DriftReminderWorkAttemptStore processB =
        DriftReminderWorkAttemptStore(database, processIdProvider: () => 202);
    final ReminderWorkAttemptTarget target = await _prepare(processA);

    final ReminderWorkAttemptReservation first = await processA
        .reserveExecution(target: target, nowUtcMs: _utc(9, 5));
    final ReminderWorkAttemptReservation second = await processB
        .reserveExecution(target: target, nowUtcMs: _utc(9, 6));

    expect(first.status, ReminderWorkAttemptReservationStatus.reserved);
    expect(
      second.status,
      ReminderWorkAttemptReservationStatus.alreadyInProgress,
    );
    expect(second.attemptCount, 1);
    final ReminderWorkAttempt row = (await database
        .select(database.reminderWorkAttempts)
        .getSingle());
    expect(row.ownerProcessId, 101);
    expect(row.leaseUntilUtcMs, _utc(9, 15));
    expect(row.attemptCount, 1);
  });

  test(
    'a different process can recover an expired lease before opportunity expiry',
    () async {
      final AppDatabase database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final DriftReminderWorkAttemptStore processA =
          DriftReminderWorkAttemptStore(database, processIdProvider: () => 101);
      final DriftReminderWorkAttemptStore processB =
          DriftReminderWorkAttemptStore(database, processIdProvider: () => 202);
      final ReminderWorkAttemptTarget target = await _prepare(processA);

      expect(
        (await processA.reserveExecution(
          target: target,
          nowUtcMs: _utc(9, 0),
        )).attemptCount,
        1,
      );
      final ReminderWorkAttemptReservation recovered = await processB
          .reserveExecution(target: target, nowUtcMs: _utc(9, 12));
      expect(recovered.status, ReminderWorkAttemptReservationStatus.reserved);
      expect(recovered.attemptCount, 2);
      await expectLater(
        processA.finishExecution(target: target, nowUtcMs: _utc(9, 12)),
        throwsStateError,
      );
      final ReminderWorkAttempt row = (await database
          .select(database.reminderWorkAttempts)
          .getSingle());
      expect(row.ownerProcessId, 202);
      expect(row.scheduledStartUtcMs, _utc(9, 0));
      expect(row.originalExpiryUtcMs, _utc(9, 15));
      expect(row.leaseUntilUtcMs, _utc(9, 15));
      expect(row.inProgress, isTrue);
    },
  );

  test('same-process duplicate does not consume another reservation', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final DriftReminderWorkAttemptStore store = DriftReminderWorkAttemptStore(
      database,
      processIdProvider: () => 101,
    );
    final ReminderWorkAttemptTarget target = await _prepare(store);

    expect(
      (await store.reserveExecution(
        target: target,
        nowUtcMs: _utc(9, 5),
      )).status,
      ReminderWorkAttemptReservationStatus.reserved,
    );
    final ReminderWorkAttemptReservation duplicate = await store
        .reserveExecution(target: target, nowUtcMs: _utc(9, 6));

    expect(
      duplicate.status,
      ReminderWorkAttemptReservationStatus.alreadyInProgress,
    );
    expect(duplicate.attemptCount, 1);
    expect(
      (await database.select(database.reminderWorkAttempts).getSingle())
          .attemptCount,
      1,
    );
  });

  test('lease recovery never exceeds three total reservations', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final DriftReminderWorkAttemptStore processA =
        DriftReminderWorkAttemptStore(database, processIdProvider: () => 101);
    final DriftReminderWorkAttemptStore processB =
        DriftReminderWorkAttemptStore(database, processIdProvider: () => 202);
    final DriftReminderWorkAttemptStore processC =
        DriftReminderWorkAttemptStore(database, processIdProvider: () => 303);
    final ReminderWorkAttemptTarget target = await _prepare(processA);

    expect(
      (await processA.reserveExecution(
        target: target,
        nowUtcMs: _utc(9, 0),
      )).attemptCount,
      1,
    );
    expect(
      (await processB.reserveExecution(
        target: target,
        nowUtcMs: _utc(9, 12),
      )).attemptCount,
      2,
    );
    await processB.finishExecution(target: target, nowUtcMs: _utc(9, 12));
    expect(
      (await processC.reserveExecution(
        target: target,
        nowUtcMs: _utc(9, 13),
      )).attemptCount,
      3,
    );

    final ReminderWorkAttemptReservation exhausted = await processA
        .reserveExecution(target: target, nowUtcMs: _utc(9, 14));
    expect(exhausted.status, ReminderWorkAttemptReservationStatus.exhausted);
    expect(exhausted.attemptCount, 3);
    expect(
      (await database.select(database.reminderWorkAttempts).getSingle())
          .attemptCount,
      3,
    );
  });

  test(
    'lease recovery and changed settings preserve original expiry',
    () async {
      final AppDatabase database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final DriftReminderWorkAttemptStore processA =
          DriftReminderWorkAttemptStore(database, processIdProvider: () => 101);
      final DriftReminderWorkAttemptStore processB =
          DriftReminderWorkAttemptStore(database, processIdProvider: () => 202);
      final ReminderWorkAttemptTarget target = await _prepare(processA);
      await processA.reserveExecution(target: target, nowUtcMs: _utc(9, 0));
      await processB.reserveExecution(target: target, nowUtcMs: _utc(9, 12));

      final ReminderWorkAttemptTarget prepared = await processB.prepareTarget(
        localDateKey: target.localDateKey,
        windowId: target.windowId,
        scheduledStartUtcMs: _utc(9, 10),
        originalExpiryUtcMs: _utc(9, 25),
        nowUtcMs: _utc(9, 12),
      );

      expect(prepared.scheduledStartUtcMs, _utc(9, 0));
      expect(prepared.originalExpiryUtcMs, _utc(9, 15));
      expect(
        (await database.select(database.reminderWorkAttempts).getSingle())
            .originalExpiryUtcMs,
        _utc(9, 15),
      );
    },
  );

  test('execution budget is three reservations per opportunity', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final DriftReminderWorkAttemptStore store = DriftReminderWorkAttemptStore(
      database,
    );
    final ReminderWorkAttemptTarget target = await _prepare(store);

    for (int attempt = 1; attempt <= 3; attempt++) {
      final ReminderWorkAttemptReservation reservation = await store
          .reserveExecution(target: target, nowUtcMs: _utc(9, 5));
      expect(reservation.attemptCount, attempt);
      expect(reservation.status, ReminderWorkAttemptReservationStatus.reserved);
      await store.finishExecution(target: target, nowUtcMs: _utc(9, 5));
    }
    expect(
      (await store.reserveExecution(
        target: target,
        nowUtcMs: _utc(9, 5),
      )).status,
      ReminderWorkAttemptReservationStatus.exhausted,
    );
  });

  test('stale work input cannot reserve a changed target', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final DriftReminderWorkAttemptStore store = DriftReminderWorkAttemptStore(
      database,
    );
    final ReminderWorkAttemptTarget target = await _prepare(store);
    await store.prepareTarget(
      localDateKey: target.localDateKey,
      windowId: target.windowId,
      scheduledStartUtcMs: _utc(9, 10),
      originalExpiryUtcMs: _utc(9, 25),
      nowUtcMs: _utc(8, 55),
    );

    expect(
      (await store.reserveExecution(
        target: target,
        nowUtcMs: _utc(9, 5),
      )).status,
      ReminderWorkAttemptReservationStatus.staleTarget,
    );
  });
}

Future<ReminderWorkAttemptTarget> _prepare(
  DriftReminderWorkAttemptStore store, {
  int? catchUpUntilUtcMs,
}) => store.prepareTarget(
  localDateKey: '2026-12-06',
  windowId: 'morning_overview',
  scheduledStartUtcMs: _utc(9, 0),
  originalExpiryUtcMs: _utc(9, 15),
  catchUpUntilUtcMs: catchUpUntilUtcMs,
  nowUtcMs: _utc(8, 50),
);

int _utc(int hour, int minute) =>
    DateTime.utc(2026, 12, 6, hour, minute).millisecondsSinceEpoch;
