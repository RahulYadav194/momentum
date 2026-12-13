import 'dart:io';

import 'package:drift/drift.dart';
import 'package:momentum/core/database/app_database.dart' as db;

import '../application/reminder_evaluation_coordinator.dart';
import '../application/reminder_work_attempts.dart';

class DriftReminderWorkAttemptStore implements ReminderWorkAttemptStore {
  DriftReminderWorkAttemptStore(
    this._database, {
    int Function()? processIdProvider,
  }) : _processIdProvider = processIdProvider ?? (() => pid);

  static const int maximumExecutions = 3;
  static const Duration executionLease = Duration(minutes: 12);

  final db.AppDatabase _database;
  final int Function() _processIdProvider;

  @override
  Future<ReminderWorkAttemptTarget> prepareTarget({
    required String localDateKey,
    required String windowId,
    required int scheduledStartUtcMs,
    required int originalExpiryUtcMs,
    required int nowUtcMs,
  }) async {
    if (originalExpiryUtcMs <= scheduledStartUtcMs ||
        originalExpiryUtcMs - scheduledStartUtcMs !=
            ReminderEvaluationCoordinator.gracePeriod.inMilliseconds) {
      throw ArgumentError(
        'A reminder work target must have the configured grace interval.',
      );
    }

    return _database.transaction(() async {
      final db.ReminderWorkAttempt? current = await _get(
        localDateKey,
        windowId,
      );
      if (current == null) {
        await _database
            .into(_database.reminderWorkAttempts)
            .insert(
              db.ReminderWorkAttemptsCompanion.insert(
                localDateKey: localDateKey,
                windowId: windowId,
                scheduledStartUtcMs: scheduledStartUtcMs,
                originalExpiryUtcMs: originalExpiryUtcMs,
                attemptCount: 0,
                inProgress: false,
                ownerProcessId: const Value<int?>(null),
                leaseUntilUtcMs: const Value<int?>(null),
                updatedAtUtcMs: nowUtcMs,
              ),
            );
        return ReminderWorkAttemptTarget(
          localDateKey: localDateKey,
          windowId: windowId,
          scheduledStartUtcMs: scheduledStartUtcMs,
          originalExpiryUtcMs: originalExpiryUtcMs,
        );
      }

      final bool targetUnchanged =
          current.scheduledStartUtcMs == scheduledStartUtcMs &&
          current.originalExpiryUtcMs == originalExpiryUtcMs;
      if (targetUnchanged || current.attemptCount > 0 || current.inProgress) {
        return _toTarget(current);
      }

      final int changedRows =
          await (_database.update(_database.reminderWorkAttempts)..where(
                (row) =>
                    row.localDateKey.equals(localDateKey) &
                    row.windowId.equals(windowId) &
                    row.attemptCount.equals(0) &
                    row.inProgress.equals(false),
              ))
              .write(
                db.ReminderWorkAttemptsCompanion(
                  scheduledStartUtcMs: Value(scheduledStartUtcMs),
                  originalExpiryUtcMs: Value(originalExpiryUtcMs),
                  updatedAtUtcMs: Value(nowUtcMs),
                ),
              );
      if (changedRows != 1) {
        throw StateError('The reminder work target changed concurrently.');
      }
      return ReminderWorkAttemptTarget(
        localDateKey: localDateKey,
        windowId: windowId,
        scheduledStartUtcMs: scheduledStartUtcMs,
        originalExpiryUtcMs: originalExpiryUtcMs,
      );
    });
  }

  @override
  Future<ReminderWorkAttemptReservation> reserveExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  }) async {
    return _database.transaction(() async {
      final db.ReminderWorkAttempt? current = await _get(
        target.localDateKey,
        target.windowId,
      );
      if (current == null || !_toTarget(current).matches(target)) {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.staleTarget,
          attemptCount: current?.attemptCount ?? 0,
        );
      }
      if (nowUtcMs < target.scheduledStartUtcMs ||
          nowUtcMs >= target.originalExpiryUtcMs) {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.expired,
          attemptCount: current.attemptCount,
        );
      }
      if (current.attemptCount >= maximumExecutions) {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.exhausted,
          attemptCount: current.attemptCount,
        );
      }
      final int processId = _processIdProvider();
      if (current.inProgress && current.leaseUntilUtcMs! > nowUtcMs) {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.alreadyInProgress,
          attemptCount: current.attemptCount,
        );
      }

      final int leaseUntilUtcMs = <int>[
        nowUtcMs + executionLease.inMilliseconds,
        target.originalExpiryUtcMs,
      ].reduce((int first, int second) => first < second ? first : second);
      final int updatedRows =
          await (_database.update(_database.reminderWorkAttempts)..where(
                (row) =>
                    row.localDateKey.equals(target.localDateKey) &
                    row.windowId.equals(target.windowId) &
                    row.scheduledStartUtcMs.equals(target.scheduledStartUtcMs) &
                    row.originalExpiryUtcMs.equals(target.originalExpiryUtcMs) &
                    row.attemptCount.equals(current.attemptCount) &
                    row.inProgress.equals(current.inProgress) &
                    (current.ownerProcessId == null
                        ? row.ownerProcessId.isNull()
                        : row.ownerProcessId.equals(current.ownerProcessId!)) &
                    (current.leaseUntilUtcMs == null
                        ? row.leaseUntilUtcMs.isNull()
                        : row.leaseUntilUtcMs.equals(current.leaseUntilUtcMs!)),
              ))
              .write(
                db.ReminderWorkAttemptsCompanion(
                  attemptCount: Value(current.attemptCount + 1),
                  inProgress: const Value(true),
                  ownerProcessId: Value(processId),
                  leaseUntilUtcMs: Value(leaseUntilUtcMs),
                  updatedAtUtcMs: Value(nowUtcMs),
                ),
              );
      if (updatedRows != 1) {
        final db.ReminderWorkAttempt? winner = await _get(
          target.localDateKey,
          target.windowId,
        );
        return ReminderWorkAttemptReservation(
          status: winner?.inProgress == true
              ? ReminderWorkAttemptReservationStatus.alreadyInProgress
              : ReminderWorkAttemptReservationStatus.staleTarget,
          attemptCount: winner?.attemptCount ?? current.attemptCount,
        );
      }
      return ReminderWorkAttemptReservation(
        status: ReminderWorkAttemptReservationStatus.reserved,
        attemptCount: current.attemptCount + 1,
      );
    });
  }

  @override
  Future<void> finishExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  }) async {
    final int updatedRows =
        await (_database.update(_database.reminderWorkAttempts)..where(
              (row) =>
                  row.localDateKey.equals(target.localDateKey) &
                  row.windowId.equals(target.windowId) &
                  row.scheduledStartUtcMs.equals(target.scheduledStartUtcMs) &
                  row.originalExpiryUtcMs.equals(target.originalExpiryUtcMs) &
                  row.inProgress.equals(true) &
                  row.ownerProcessId.equals(_processIdProvider()),
            ))
            .write(
              db.ReminderWorkAttemptsCompanion(
                inProgress: const Value(false),
                ownerProcessId: const Value<int?>(null),
                leaseUntilUtcMs: const Value<int?>(null),
                updatedAtUtcMs: Value(nowUtcMs),
              ),
            );
    if (updatedRows != 1) {
      throw StateError('The reserved reminder work attempt was lost.');
    }
  }

  Future<db.ReminderWorkAttempt?> _get(String localDateKey, String windowId) {
    return (_database.select(_database.reminderWorkAttempts)..where(
          (row) =>
              row.localDateKey.equals(localDateKey) &
              row.windowId.equals(windowId),
        ))
        .getSingleOrNull();
  }

  ReminderWorkAttemptTarget _toTarget(db.ReminderWorkAttempt row) =>
      ReminderWorkAttemptTarget(
        localDateKey: row.localDateKey,
        windowId: row.windowId,
        scheduledStartUtcMs: row.scheduledStartUtcMs,
        originalExpiryUtcMs: row.originalExpiryUtcMs,
      );
}
