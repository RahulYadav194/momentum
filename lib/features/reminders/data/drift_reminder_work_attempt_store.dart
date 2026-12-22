import 'dart:io';

import 'package:drift/drift.dart';
import 'package:momentum/core/database/app_database.dart' as db;

import '../application/reminder_evaluation_coordinator.dart';
import '../application/reminder_work_attempts.dart';
import '../domain/reminder_catch_up_policy.dart';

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
  Future<ReminderOpportunityState?> getOpportunityState({
    required String localDateKey,
    required String windowId,
  }) async {
    final db.ReminderWorkAttempt? row = await _get(localDateKey, windowId);
    if (row == null) return null;
    return _stateFromCode(row.opportunityState);
  }

  @override
  Future<ReminderWorkAttemptTarget> prepareTarget({
    required String localDateKey,
    required String windowId,
    required int scheduledStartUtcMs,
    required int originalExpiryUtcMs,
    int? catchUpUntilUtcMs,
    required int nowUtcMs,
  }) async {
    if (originalExpiryUtcMs <= scheduledStartUtcMs ||
        originalExpiryUtcMs - scheduledStartUtcMs !=
            ReminderEvaluationCoordinator.gracePeriod.inMilliseconds) {
      throw ArgumentError(
        'A reminder work target must have the configured grace interval.',
      );
    }
    final int resolvedCatchUpUntilUtcMs =
        catchUpUntilUtcMs ?? originalExpiryUtcMs;
    if (resolvedCatchUpUntilUtcMs < scheduledStartUtcMs ||
        resolvedCatchUpUntilUtcMs >
            scheduledStartUtcMs +
                ReminderCatchUpPolicy.maximumDelay.inMilliseconds) {
      throw ArgumentError.value(
        resolvedCatchUpUntilUtcMs,
        'catchUpUntilUtcMs',
        'Must be within the approved catch-up horizon.',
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
                catchUpUntilUtcMs: Value(resolvedCatchUpUntilUtcMs),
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
          catchUpUntilUtcMs: resolvedCatchUpUntilUtcMs,
        );
      }

      final bool targetUnchanged =
          current.scheduledStartUtcMs == scheduledStartUtcMs &&
          current.originalExpiryUtcMs == originalExpiryUtcMs &&
          current.catchUpUntilUtcMs == resolvedCatchUpUntilUtcMs;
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
                  catchUpUntilUtcMs: Value(resolvedCatchUpUntilUtcMs),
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
        catchUpUntilUtcMs: resolvedCatchUpUntilUtcMs,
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
      if (current == null || !_toTarget(current).hasSameOpportunity(target)) {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.staleTarget,
          attemptCount: current?.attemptCount ?? 0,
        );
      }
      final ReminderWorkAttemptTarget currentTarget = _toTarget(current);
      if (current.opportunityState == 'superseded') {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.coalesced,
          attemptCount: current.attemptCount,
          target: currentTarget,
          coalescedIntoWindowId: current.coalescedIntoWindowId,
        );
      }
      if (current.opportunityState == 'submitting') {
        if (current.inProgress && current.leaseUntilUtcMs! > nowUtcMs) {
          return ReminderWorkAttemptReservation(
            status: ReminderWorkAttemptReservationStatus.alreadyInProgress,
            attemptCount: current.attemptCount,
            target: currentTarget,
          );
        }
        await (_database.update(_database.reminderWorkAttempts)..where(
              (row) =>
                  row.localDateKey.equals(target.localDateKey) &
                  row.windowId.equals(target.windowId) &
                  row.opportunityState.equals('submitting') &
                  row.inProgress.equals(current.inProgress),
            ))
            .write(
              db.ReminderWorkAttemptsCompanion(
                opportunityState: const Value('outcome_unknown'),
                inProgress: const Value(false),
                ownerProcessId: const Value<int?>(null),
                leaseUntilUtcMs: const Value<int?>(null),
                updatedAtUtcMs: Value(nowUtcMs),
              ),
            );
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.alreadyProcessed,
          attemptCount: current.attemptCount,
          target: currentTarget,
        );
      }
      if (<String>{
        'platform_accepted',
        'submission_failed',
        'permanently_skipped',
        'expired',
      }.contains(current.opportunityState)) {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.alreadyProcessed,
          attemptCount: current.attemptCount,
          target: currentTarget,
        );
      }
      final int effectiveDeadlineUtcMs =
          currentTarget.effectiveCatchUpUntilUtcMs;
      if (nowUtcMs < currentTarget.scheduledStartUtcMs) {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.expired,
          attemptCount: current.attemptCount,
          target: currentTarget,
        );
      }
      if (nowUtcMs >= effectiveDeadlineUtcMs) {
        await (_database.update(_database.reminderWorkAttempts)..where(
              (row) =>
                  row.localDateKey.equals(target.localDateKey) &
                  row.windowId.equals(target.windowId) &
                  row.scheduledStartUtcMs.equals(target.scheduledStartUtcMs) &
                  row.originalExpiryUtcMs.equals(target.originalExpiryUtcMs) &
                  row.inProgress.equals(false),
            ))
            .write(
              db.ReminderWorkAttemptsCompanion(
                opportunityState: const Value('expired'),
                updatedAtUtcMs: Value(nowUtcMs),
              ),
            );
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.expired,
          attemptCount: current.attemptCount,
          target: currentTarget,
        );
      }
      if (current.attemptCount >= maximumExecutions) {
        await (_database.update(_database.reminderWorkAttempts)..where(
              (row) =>
                  row.localDateKey.equals(target.localDateKey) &
                  row.windowId.equals(target.windowId) &
                  row.scheduledStartUtcMs.equals(target.scheduledStartUtcMs) &
                  row.originalExpiryUtcMs.equals(target.originalExpiryUtcMs) &
                  row.inProgress.equals(false),
            ))
            .write(
              db.ReminderWorkAttemptsCompanion(
                opportunityState: const Value('permanently_skipped'),
                updatedAtUtcMs: Value(nowUtcMs),
              ),
            );
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.exhausted,
          attemptCount: current.attemptCount,
          target: currentTarget,
        );
      }
      final int processId = _processIdProvider();
      if (current.inProgress && current.leaseUntilUtcMs! > nowUtcMs) {
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.alreadyInProgress,
          attemptCount: current.attemptCount,
          target: currentTarget,
        );
      }

      final List<db.ReminderWorkAttempt> sameDateAttempts =
          await (_database.select(_database.reminderWorkAttempts)
                ..where((row) => row.localDateKey.equals(target.localDateKey)))
              .get();
      db.ReminderWorkAttempt? activeMissedOpportunity;
      if (nowUtcMs >= target.originalExpiryUtcMs) {
        for (final db.ReminderWorkAttempt sibling in sameDateAttempts) {
          if (sibling.windowId != target.windowId &&
              sibling.originalExpiryUtcMs <= nowUtcMs &&
              _effectiveDeadline(sibling) > nowUtcMs &&
              (sibling.inProgress ||
                  sibling.opportunityState == 'submitting' ||
                  sibling.opportunityState == 'platform_accepted' ||
                  sibling.opportunityState == 'outcome_unknown')) {
            activeMissedOpportunity = sibling;
            break;
          }
        }
      }
      if (activeMissedOpportunity != null) {
        await (_database.update(_database.reminderWorkAttempts)..where(
              (row) =>
                  row.localDateKey.equals(target.localDateKey) &
                  row.windowId.equals(target.windowId) &
                  row.opportunityState.equals(current.opportunityState) &
                  row.inProgress.equals(false),
            ))
            .write(
              db.ReminderWorkAttemptsCompanion(
                opportunityState: const Value('superseded'),
                coalescedIntoWindowId: Value(activeMissedOpportunity.windowId),
                updatedAtUtcMs: Value(nowUtcMs),
              ),
            );
        return ReminderWorkAttemptReservation(
          status: ReminderWorkAttemptReservationStatus.coalesced,
          attemptCount: current.attemptCount,
          target: currentTarget,
          coalescedIntoWindowId: activeMissedOpportunity.windowId,
        );
      }

      final List<ReminderCoalescedOpportunity> coalescedOpportunities =
          <ReminderCoalescedOpportunity>[];
      for (final db.ReminderWorkAttempt sibling in sameDateAttempts) {
        if (sibling.windowId == target.windowId || sibling.inProgress) {
          continue;
        }
        final int siblingDeadline = _effectiveDeadline(sibling);
        if (sibling.scheduledStartUtcMs > nowUtcMs ||
            sibling.originalExpiryUtcMs > nowUtcMs ||
            siblingDeadline <= nowUtcMs) {
          if (siblingDeadline <= nowUtcMs &&
              (sibling.opportunityState == 'pending' ||
                  sibling.opportunityState == 'eligible' ||
                  sibling.opportunityState == 'claimed')) {
            await (_database.update(_database.reminderWorkAttempts)..where(
                  (row) =>
                      row.localDateKey.equals(sibling.localDateKey) &
                      row.windowId.equals(sibling.windowId) &
                      row.opportunityState.equals(sibling.opportunityState) &
                      row.inProgress.equals(false),
                ))
                .write(
                  db.ReminderWorkAttemptsCompanion(
                    opportunityState: const Value('expired'),
                    updatedAtUtcMs: Value(nowUtcMs),
                  ),
                );
          }
          continue;
        }
        if (sibling.opportunityState != 'pending' &&
            sibling.opportunityState != 'eligible' &&
            sibling.opportunityState != 'claimed') {
          continue;
        }
        final int updatedSiblingRows =
            await (_database.update(_database.reminderWorkAttempts)..where(
                  (row) =>
                      row.localDateKey.equals(sibling.localDateKey) &
                      row.windowId.equals(sibling.windowId) &
                      row.opportunityState.equals(sibling.opportunityState) &
                      row.inProgress.equals(false),
                ))
                .write(
                  db.ReminderWorkAttemptsCompanion(
                    opportunityState: const Value('superseded'),
                    coalescedIntoWindowId: Value(target.windowId),
                    updatedAtUtcMs: Value(nowUtcMs),
                  ),
                );
        if (updatedSiblingRows == 1) {
          coalescedOpportunities.add(
            ReminderCoalescedOpportunity(
              windowId: sibling.windowId,
              scheduledStartUtcMs: sibling.scheduledStartUtcMs,
              originalExpiryUtcMs: sibling.originalExpiryUtcMs,
              catchUpUntilUtcMs: sibling.catchUpUntilUtcMs,
            ),
          );
        }
      }

      final int leaseUntilUtcMs = <int>[
        nowUtcMs + executionLease.inMilliseconds,
        effectiveDeadlineUtcMs,
      ].reduce((int first, int second) => first < second ? first : second);
      final int updatedRows =
          await (_database.update(_database.reminderWorkAttempts)..where(
                (row) =>
                    row.localDateKey.equals(target.localDateKey) &
                    row.windowId.equals(target.windowId) &
                    row.scheduledStartUtcMs.equals(target.scheduledStartUtcMs) &
                    row.originalExpiryUtcMs.equals(target.originalExpiryUtcMs) &
                    (current.catchUpUntilUtcMs == null
                        ? row.catchUpUntilUtcMs.isNull()
                        : row.catchUpUntilUtcMs.equals(
                            current.catchUpUntilUtcMs!,
                          )) &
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
                  opportunityState: const Value('claimed'),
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
          target: winner == null ? null : _toTarget(winner),
        );
      }
      return ReminderWorkAttemptReservation(
        status: ReminderWorkAttemptReservationStatus.reserved,
        attemptCount: current.attemptCount + 1,
        target: currentTarget,
        coalescedOpportunities: List<ReminderCoalescedOpportunity>.unmodifiable(
          coalescedOpportunities,
        ),
      );
    });
  }

  @override
  Future<void> setOpportunityState({
    required ReminderWorkAttemptTarget target,
    required ReminderOpportunityState state,
    required int nowUtcMs,
    String? coalescedIntoWindowId,
  }) async => _database.transaction(() async {
    final db.ReminderWorkAttempt? current = await _get(
      target.localDateKey,
      target.windowId,
    );
    if (current == null ||
        current.scheduledStartUtcMs != target.scheduledStartUtcMs ||
        current.originalExpiryUtcMs != target.originalExpiryUtcMs) {
      throw StateError('The reminder opportunity target no longer matches.');
    }
    if (current.opportunityState == 'superseded') {
      throw StateError('A superseded reminder opportunity cannot be updated.');
    }
    if (state == ReminderOpportunityState.submitting &&
        current.opportunityState != 'claimed' &&
        current.opportunityState != 'eligible' &&
        current.opportunityState != 'submitting') {
      throw StateError('Only a claimed eligible opportunity can submit.');
    }
    if ((state == ReminderOpportunityState.platformAccepted ||
            state == ReminderOpportunityState.submissionFailed ||
            state == ReminderOpportunityState.outcomeUnknown) &&
        current.opportunityState != 'submitting' &&
        current.opportunityState != _stateCode(state)) {
      throw StateError('Only a submitting opportunity can finish submission.');
    }
    final int updatedRows =
        await (_database.update(_database.reminderWorkAttempts)..where(
              (row) =>
                  row.localDateKey.equals(target.localDateKey) &
                  row.windowId.equals(target.windowId) &
                  row.scheduledStartUtcMs.equals(target.scheduledStartUtcMs) &
                  row.originalExpiryUtcMs.equals(target.originalExpiryUtcMs) &
                  row.opportunityState.equals(current.opportunityState),
            ))
            .write(
              db.ReminderWorkAttemptsCompanion(
                opportunityState: Value(_stateCode(state)),
                coalescedIntoWindowId: Value(coalescedIntoWindowId),
                updatedAtUtcMs: Value(nowUtcMs),
              ),
            );
    if (updatedRows != 1) {
      throw StateError('The reminder opportunity state could not be updated.');
    }
  });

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
                  row.catchUpUntilUtcMs.equals(
                    target.catchUpUntilUtcMs ?? target.originalExpiryUtcMs,
                  ) &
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
        catchUpUntilUtcMs: row.catchUpUntilUtcMs,
      );

  int _effectiveDeadline(db.ReminderWorkAttempt row) {
    final int? catchUpUntilUtcMs = row.catchUpUntilUtcMs;
    return catchUpUntilUtcMs != null &&
            catchUpUntilUtcMs > row.originalExpiryUtcMs
        ? catchUpUntilUtcMs
        : row.originalExpiryUtcMs;
  }

  String _stateCode(ReminderOpportunityState state) => switch (state) {
    ReminderOpportunityState.pending => 'pending',
    ReminderOpportunityState.eligible => 'eligible',
    ReminderOpportunityState.claimed => 'claimed',
    ReminderOpportunityState.submitting => 'submitting',
    ReminderOpportunityState.platformAccepted => 'platform_accepted',
    ReminderOpportunityState.submissionFailed => 'submission_failed',
    ReminderOpportunityState.outcomeUnknown => 'outcome_unknown',
    ReminderOpportunityState.permanentlySkipped => 'permanently_skipped',
    ReminderOpportunityState.expired => 'expired',
    ReminderOpportunityState.superseded => 'superseded',
  };

  ReminderOpportunityState _stateFromCode(String code) => switch (code) {
    'pending' => ReminderOpportunityState.pending,
    'eligible' => ReminderOpportunityState.eligible,
    'claimed' => ReminderOpportunityState.claimed,
    'submitting' => ReminderOpportunityState.submitting,
    'platform_accepted' => ReminderOpportunityState.platformAccepted,
    'submission_failed' => ReminderOpportunityState.submissionFailed,
    'outcome_unknown' => ReminderOpportunityState.outcomeUnknown,
    'permanently_skipped' => ReminderOpportunityState.permanentlySkipped,
    'expired' => ReminderOpportunityState.expired,
    'superseded' => ReminderOpportunityState.superseded,
    _ => throw FormatException('Unknown reminder opportunity state: $code'),
  };
}
