import 'package:drift/drift.dart';
import 'package:momentum/core/database/app_database.dart' as db;
import 'package:momentum/features/reminders/domain/reminder_check_in_record.dart'
    as domain;
import 'package:momentum/features/reminders/domain/reminder_check_in_window.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';
import 'package:momentum/features/reminders/domain/reminder_preferences.dart';
import 'package:momentum/features/reminders/domain/reminder_repository.dart';

class DriftReminderRepository implements ReminderRepository {
  DriftReminderRepository(this._database);

  static const String _localPreferencesId = 'local';

  final db.AppDatabase _database;

  @override
  Future<ReminderSettingsSnapshot> getSettingsSnapshot() async {
    return _database.transaction(() async {
      final db.ReminderPreference preference = await (_database.select(
        _database.reminderPreferences,
      )..where((row) => row.id.equals(_localPreferencesId))).getSingle();
      final List<db.ReminderWindowPreference> windowRows = await _database
          .select(_database.reminderWindowPreferences)
          .get();
      final ReminderPreferences preferences = _validatePreferences(
        remindersEnabled: preference.remindersEnabled,
        quietHoursEnabled: preference.quietHoursEnabled,
        quietHoursStartMinute: preference.quietHoursStartMinute,
        quietHoursEndMinute: preference.quietHoursEndMinute,
        updatedAtUtcMs: preference.updatedAtUtcMs,
      );
      final List<ReminderCheckInWindow> windows =
          List<ReminderCheckInWindow>.of(_toWindows(windowRows));
      windows.sort(
        (ReminderCheckInWindow first, ReminderCheckInWindow second) =>
            (first.localHour * 60 + first.localMinute).compareTo(
              second.localHour * 60 + second.localMinute,
            ),
      );
      return ReminderSettingsSnapshot(
        preferences: preferences,
        windows: List<ReminderCheckInWindow>.unmodifiable(windows),
      );
    });
  }

  @override
  Future<ReminderPreferences> getPreferences() async {
    final db.ReminderPreference row =
        await (_database.select(
              _database.reminderPreferences,
            )..where((preference) => preference.id.equals(_localPreferencesId)))
            .getSingle();
    return _toPreferences(row);
  }

  @override
  Stream<ReminderPreferences> watchPreferences() {
    return (_database.select(_database.reminderPreferences)
          ..where((preference) => preference.id.equals(_localPreferencesId)))
        .watchSingle()
        .map(_toPreferences);
  }

  @override
  Future<List<ReminderCheckInWindow>> getWindowPreferences() async {
    final List<db.ReminderWindowPreference> rows = await _database
        .select(_database.reminderWindowPreferences)
        .get();
    return _toWindows(rows);
  }

  @override
  Stream<List<ReminderCheckInWindow>> watchWindowPreferences() {
    return _database
        .select(_database.reminderWindowPreferences)
        .watch()
        .map(_toWindows);
  }

  @override
  Future<void> setRemindersEnabled(bool enabled) async {
    await _database.transaction(() async {
      final ReminderPreferences current = await getPreferences();
      _validatePreferences(
        remindersEnabled: enabled,
        quietHoursEnabled: current.quietHoursEnabled,
        quietHoursStartMinute: current.quietHoursStartMinute,
        quietHoursEndMinute: current.quietHoursEndMinute,
        updatedAtUtcMs: _nowUtcMs,
      );
      await (_database.update(_database.reminderPreferences)
            ..where((preference) => preference.id.equals(_localPreferencesId)))
          .write(
            db.ReminderPreferencesCompanion(
              remindersEnabled: Value(enabled),
              updatedAtUtcMs: Value(_nowUtcMs),
            ),
          );
    });
  }

  @override
  Future<void> setQuietHours({
    required bool enabled,
    required int startMinute,
    required int endMinute,
  }) async {
    _validatePreferences(
      remindersEnabled: false,
      quietHoursEnabled: enabled,
      quietHoursStartMinute: startMinute,
      quietHoursEndMinute: endMinute,
      updatedAtUtcMs: _nowUtcMs,
    );
    await _database.transaction(() async {
      await getPreferences();
      await (_database.update(_database.reminderPreferences)
            ..where((preference) => preference.id.equals(_localPreferencesId)))
          .write(
            db.ReminderPreferencesCompanion(
              quietHoursEnabled: Value(enabled),
              quietHoursStartMinute: Value(startMinute),
              quietHoursEndMinute: Value(endMinute),
              updatedAtUtcMs: Value(_nowUtcMs),
            ),
          );
    });
  }

  @override
  Future<void> updateWindowPreference({
    required String windowId,
    bool? enabled,
    int? localMinuteOfDay,
  }) async {
    _defaultWindowForId(windowId);
    if (localMinuteOfDay != null) {
      _validateMinuteOfDay(localMinuteOfDay);
    }

    await _database.transaction(() async {
      final List<db.ReminderWindowPreference> currentRows = await _database
          .select(_database.reminderWindowPreferences)
          .get();
      final List<ReminderCheckInWindow> currentWindows = _toWindows(
        currentRows,
      );
      final ReminderCheckInWindow current = currentWindows.singleWhere(
        (ReminderCheckInWindow window) => window.id == windowId,
      );
      final int proposedMinute =
          localMinuteOfDay ?? current.localHour * 60 + current.localMinute;

      if (currentWindows.any(
        (ReminderCheckInWindow window) =>
            window.id != windowId &&
            window.localHour * 60 + window.localMinute == proposedMinute,
      )) {
        throw ArgumentError.value(
          proposedMinute,
          'localMinuteOfDay',
          'Check-in window times must be unique.',
        );
      }

      await (_database.update(
        _database.reminderWindowPreferences,
      )..where((preference) => preference.windowId.equals(windowId))).write(
        db.ReminderWindowPreferencesCompanion(
          enabled: enabled == null ? const Value.absent() : Value(enabled),
          localMinuteOfDay: Value(proposedMinute),
          updatedAtUtcMs: Value(_nowUtcMs),
        ),
      );
    });
  }

  @override
  Future<domain.ReminderCheckInRecord?> getCheckInRecord({
    required String localDateKey,
    required String windowId,
  }) async {
    _validateOpportunityKey(localDateKey, windowId);
    final db.ReminderCheckInRecord? row =
        await (_database.select(_database.reminderCheckInRecords)..where(
              (record) =>
                  record.localDateKey.equals(localDateKey) &
                  record.windowId.equals(windowId),
            ))
            .getSingleOrNull();
    return row == null ? null : _toRecord(row);
  }

  @override
  Future<domain.ReminderClaimResult> claimCheckInOpportunity({
    required String localDateKey,
    required String windowId,
    required int windowMinuteOfDay,
    required int evaluatedAtUtcMs,
    int? opportunityExpiryUtcMs,
    int? catchUpUntilUtcMs,
  }) async {
    final domain.ReminderCheckInRecord proposed =
        domain.ReminderCheckInRecord.claim(
          localDateKey: localDateKey,
          windowId: windowId,
          windowMinuteOfDay: windowMinuteOfDay,
          evaluatedAtUtcMs: evaluatedAtUtcMs,
          opportunityExpiryUtcMs: opportunityExpiryUtcMs,
          catchUpUntilUtcMs: catchUpUntilUtcMs,
        );

    return _database.transaction(() async {
      final db.ReminderCheckInRecord? inserted = await _database
          .into(_database.reminderCheckInRecords)
          .insertReturningOrNull(
            _toCompanion(proposed),
            mode: InsertMode.insertOrIgnore,
          );
      if (inserted != null) {
        return domain.ReminderClaimResult(
          claimed: true,
          record: _toRecord(inserted),
        );
      }

      final db.ReminderCheckInRecord? existing =
          await (_database.select(_database.reminderCheckInRecords)..where(
                (record) =>
                    record.localDateKey.equals(localDateKey) &
                    record.windowId.equals(windowId),
              ))
              .getSingleOrNull();
      if (existing == null) {
        throw StateError(
          'The reminder opportunity could not be claimed or retrieved.',
        );
      }
      return domain.ReminderClaimResult(
        claimed: false,
        record: _toRecord(existing),
      );
    });
  }

  @override
  Future<domain.ReminderDecisionPersistenceResult> claimAndRecordDecision({
    required String localDateKey,
    required String windowId,
    required int windowMinuteOfDay,
    required int evaluatedAtUtcMs,
    int? opportunityExpiryUtcMs,
    int? catchUpUntilUtcMs,
    required ReminderDecisionReason decisionCode,
  }) async {
    _validateOpportunityKey(localDateKey, windowId);
    final domain.ReminderCheckInRecord proposed = domain.ReminderCheckInRecord(
      localDateKey: localDateKey,
      windowId: windowId,
      windowMinuteOfDay: windowMinuteOfDay,
      evaluatedAtUtcMs: evaluatedAtUtcMs,
      opportunityExpiryUtcMs: opportunityExpiryUtcMs,
      catchUpUntilUtcMs: catchUpUntilUtcMs,
      decisionCode: decisionCode,
      state: decisionCode == ReminderDecisionReason.eligible
          ? domain.ReminderCheckInState.ready
          : domain.ReminderCheckInState.suppressed,
      attemptCount: 0,
      lastAttemptAtUtcMs: null,
      platformAcceptedAtUtcMs: null,
      lastErrorCode: null,
    );

    return _database.transaction(() async {
      final db.ReminderCheckInRecord? inserted = await _database
          .into(_database.reminderCheckInRecords)
          .insertReturningOrNull(
            _toCompanion(proposed),
            mode: InsertMode.insertOrIgnore,
          );
      if (inserted != null) {
        return domain.ReminderDecisionPersistenceResult(
          outcome: domain.ReminderDecisionPersistenceOutcome.claimed,
          record: _toRecord(inserted),
        );
      }

      final db.ReminderCheckInRecord? existing =
          await (_database.select(_database.reminderCheckInRecords)..where(
                (record) =>
                    record.localDateKey.equals(localDateKey) &
                    record.windowId.equals(windowId),
              ))
              .getSingleOrNull();
      if (existing == null) {
        throw StateError(
          'The reminder opportunity could not be claimed or retrieved.',
        );
      }
      final domain.ReminderCheckInRecord existingDomain = _toRecord(existing);

      if (existingDomain.state == domain.ReminderCheckInState.ready &&
          existingDomain.decisionCode == null &&
          existingDomain.attemptCount == 0) {
        final int updatedRows =
            await (_database.update(_database.reminderCheckInRecords)..where(
                  (record) =>
                      record.localDateKey.equals(localDateKey) &
                      record.windowId.equals(windowId) &
                      record.state.equals(
                        domain.ReminderCheckInState.ready.code,
                      ) &
                      record.decisionCode.isNull() &
                      record.attemptCount.equals(0),
                ))
                .write(
                  db.ReminderCheckInRecordsCompanion(
                    decisionCode: Value(decisionCode.code),
                    state: Value(
                      decisionCode == ReminderDecisionReason.eligible
                          ? domain.ReminderCheckInState.ready.code
                          : domain.ReminderCheckInState.suppressed.code,
                    ),
                  ),
                );
        if (updatedRows == 1) {
          final db.ReminderCheckInRecord recovered =
              await (_database.select(_database.reminderCheckInRecords)..where(
                    (record) =>
                        record.localDateKey.equals(localDateKey) &
                        record.windowId.equals(windowId),
                  ))
                  .getSingle();
          return domain.ReminderDecisionPersistenceResult(
            outcome:
                domain.ReminderDecisionPersistenceOutcome.recoveredProvisional,
            record: _toRecord(recovered),
          );
        }

        final db.ReminderCheckInRecord? winner =
            await (_database.select(_database.reminderCheckInRecords)..where(
                  (record) =>
                      record.localDateKey.equals(localDateKey) &
                      record.windowId.equals(windowId),
                ))
                .getSingleOrNull();
        if (winner == null) {
          throw StateError(
            'The reminder recovery outcome could not be established.',
          );
        }
        return domain.ReminderDecisionPersistenceResult(
          outcome: domain.ReminderDecisionPersistenceOutcome.duplicate,
          record: _toRecord(winner),
        );
      }

      return domain.ReminderDecisionPersistenceResult(
        outcome: domain.ReminderDecisionPersistenceOutcome.duplicate,
        record: existingDomain,
      );
    });
  }

  @override
  Future<domain.ReminderCheckInRecord> updateDecision({
    required String localDateKey,
    required String windowId,
    required ReminderDecisionReason decisionCode,
  }) async {
    _validateOpportunityKey(localDateKey, windowId);
    return _database.transaction(() async {
      final domain.ReminderCheckInRecord current = await _getRequiredRecord(
        localDateKey,
        windowId,
      );
      if (current.state != domain.ReminderCheckInState.ready ||
          current.decisionCode != null ||
          current.attemptCount != 0) {
        throw StateError('The reminder decision has already been recorded.');
      }

      final domain.ReminderCheckInState state =
          decisionCode == ReminderDecisionReason.eligible
          ? domain.ReminderCheckInState.ready
          : domain.ReminderCheckInState.suppressed;
      final int updatedRows =
          await (_database.update(_database.reminderCheckInRecords)..where(
                (record) =>
                    record.localDateKey.equals(localDateKey) &
                    record.windowId.equals(windowId) &
                    record.state.equals(
                      domain.ReminderCheckInState.ready.code,
                    ) &
                    record.decisionCode.isNull() &
                    record.attemptCount.equals(0),
              ))
              .write(
                db.ReminderCheckInRecordsCompanion(
                  decisionCode: Value(decisionCode.code),
                  state: Value(state.code),
                ),
              );
      if (updatedRows != 1) {
        throw StateError('The reminder decision changed concurrently.');
      }
      return (await _getRequiredRecord(localDateKey, windowId));
    });
  }

  @override
  Future<domain.ReminderCheckInRecord?> claimDeliveryAttempt({
    required String localDateKey,
    required String windowId,
    required int attemptedAtUtcMs,
  }) async {
    _validateOpportunityKey(localDateKey, windowId);
    final int updatedRows =
        await (_database.update(_database.reminderCheckInRecords)..where(
              (record) =>
                  record.localDateKey.equals(localDateKey) &
                  record.windowId.equals(windowId) &
                  record.state.equals(domain.ReminderCheckInState.ready.code) &
                  record.decisionCode.equals(
                    ReminderDecisionReason.eligible.code,
                  ) &
                  record.attemptCount.equals(0) &
                  (record.opportunityExpiryUtcMs.isBiggerThanValue(
                        attemptedAtUtcMs,
                      ) |
                      record.catchUpUntilUtcMs.isBiggerThanValue(
                        attemptedAtUtcMs,
                      )),
            ))
            .write(
              db.ReminderCheckInRecordsCompanion(
                state: Value(domain.ReminderCheckInState.submitting.code),
                attemptCount: const Value(1),
                lastAttemptAtUtcMs: Value(attemptedAtUtcMs),
                lastErrorCode: const Value(null),
              ),
            );
    if (updatedRows != 1) {
      return null;
    }
    return _getRequiredRecord(localDateKey, windowId);
  }

  @override
  Future<domain.ReminderCheckInRecord> recordAttempt({
    required String localDateKey,
    required String windowId,
    required int attemptedAtUtcMs,
  }) async {
    final domain.ReminderCheckInRecord? claimed = await claimDeliveryAttempt(
      localDateKey: localDateKey,
      windowId: windowId,
      attemptedAtUtcMs: attemptedAtUtcMs,
    );
    if (claimed == null) {
      throw StateError('Only a ready eligible opportunity can be attempted.');
    }
    return claimed;
  }

  @override
  Future<bool> recordDeliveryPreflightFailure({
    required String localDateKey,
    required String windowId,
    required String errorCode,
  }) async {
    _validateOpportunityKey(localDateKey, windowId);
    if (errorCode.trim().isEmpty) {
      throw ArgumentError.value(errorCode, 'errorCode');
    }
    final int updatedRows =
        await (_database.update(_database.reminderCheckInRecords)..where(
              (record) =>
                  record.localDateKey.equals(localDateKey) &
                  record.windowId.equals(windowId) &
                  record.decisionCode.equals(
                    ReminderDecisionReason.eligible.code,
                  ) &
                  record.state.equals(domain.ReminderCheckInState.ready.code) &
                  record.attemptCount.equals(0),
            ))
            .write(
              db.ReminderCheckInRecordsCompanion(
                state: Value(domain.ReminderCheckInState.failed.code),
                lastErrorCode: Value(errorCode),
              ),
            );
    return updatedRows == 1;
  }

  @override
  Future<domain.ReminderCheckInRecord> recordAttemptFailure({
    required String localDateKey,
    required String windowId,
    required String? errorCode,
    required bool outcomeUnknown,
  }) async {
    _validateOpportunityKey(localDateKey, windowId);
    if (errorCode != null && errorCode.trim().isEmpty) {
      throw ArgumentError.value(errorCode, 'errorCode');
    }
    return _database.transaction(() async {
      final domain.ReminderCheckInRecord current = await _getRequiredRecord(
        localDateKey,
        windowId,
      );
      if (current.state != domain.ReminderCheckInState.submitting) {
        throw StateError('Only a submitting opportunity can fail.');
      }
      final domain.ReminderCheckInState state = outcomeUnknown
          ? domain.ReminderCheckInState.unknown
          : domain.ReminderCheckInState.failed;
      await (_database.update(_database.reminderCheckInRecords)..where(
            (record) =>
                record.localDateKey.equals(localDateKey) &
                record.windowId.equals(windowId) &
                record.state.equals(
                  domain.ReminderCheckInState.submitting.code,
                ),
          ))
          .write(
            db.ReminderCheckInRecordsCompanion(
              state: Value(state.code),
              lastErrorCode: Value(errorCode),
            ),
          );
      return (await _getRequiredRecord(localDateKey, windowId));
    });
  }

  @override
  Future<domain.ReminderCheckInRecord> recordPlatformAcceptance({
    required String localDateKey,
    required String windowId,
    required int acceptedAtUtcMs,
  }) async {
    _validateOpportunityKey(localDateKey, windowId);
    return _database.transaction(() async {
      final domain.ReminderCheckInRecord current = await _getRequiredRecord(
        localDateKey,
        windowId,
      );
      if (current.state != domain.ReminderCheckInState.submitting ||
          current.decisionCode != ReminderDecisionReason.eligible) {
        throw StateError('Only a submitting eligible opportunity can succeed.');
      }
      await (_database.update(_database.reminderCheckInRecords)..where(
            (record) =>
                record.localDateKey.equals(localDateKey) &
                record.windowId.equals(windowId) &
                record.state.equals(
                  domain.ReminderCheckInState.submitting.code,
                ),
          ))
          .write(
            db.ReminderCheckInRecordsCompanion(
              state: Value(domain.ReminderCheckInState.acceptedByPlatform.code),
              platformAcceptedAtUtcMs: Value(acceptedAtUtcMs),
              lastErrorCode: const Value(null),
            ),
          );
      return (await _getRequiredRecord(localDateKey, windowId));
    });
  }

  @override
  Future<domain.ReminderCheckInRecord> markExpired({
    required String localDateKey,
    required String windowId,
  }) async {
    final bool expired = await tryMarkExpired(
      localDateKey: localDateKey,
      windowId: windowId,
    );
    if (!expired) {
      throw StateError('Only an unattempted ready opportunity can expire.');
    }
    return _getRequiredRecord(localDateKey, windowId);
  }

  @override
  Future<bool> tryMarkExpired({
    required String localDateKey,
    required String windowId,
  }) async {
    _validateOpportunityKey(localDateKey, windowId);
    final int updatedRows =
        await (_database.update(_database.reminderCheckInRecords)..where(
              (record) =>
                  record.localDateKey.equals(localDateKey) &
                  record.windowId.equals(windowId) &
                  record.state.equals(domain.ReminderCheckInState.ready.code) &
                  record.attemptCount.equals(0),
            ))
            .write(
              db.ReminderCheckInRecordsCompanion(
                state: Value(domain.ReminderCheckInState.expired.code),
              ),
            );
    if (updatedRows == 1) {
      return true;
    }
    final domain.ReminderCheckInRecord latest = await _getRequiredRecord(
      localDateKey,
      windowId,
    );
    return latest.state == domain.ReminderCheckInState.expired;
  }

  Future<domain.ReminderCheckInRecord> _getRequiredRecord(
    String localDateKey,
    String windowId,
  ) async {
    final db.ReminderCheckInRecord? row =
        await (_database.select(_database.reminderCheckInRecords)..where(
              (record) =>
                  record.localDateKey.equals(localDateKey) &
                  record.windowId.equals(windowId),
            ))
            .getSingleOrNull();
    if (row == null) {
      throw StateError(
        'Reminder opportunity not found: $localDateKey/$windowId',
      );
    }
    return _toRecord(row);
  }

  db.ReminderCheckInRecordsCompanion _toCompanion(
    domain.ReminderCheckInRecord record,
  ) {
    return db.ReminderCheckInRecordsCompanion.insert(
      localDateKey: record.localDateKey,
      windowId: record.windowId,
      windowMinuteOfDay: record.windowMinuteOfDay,
      evaluatedAtUtcMs: record.evaluatedAtUtcMs,
      opportunityExpiryUtcMs: Value(record.opportunityExpiryUtcMs),
      catchUpUntilUtcMs: Value(record.catchUpUntilUtcMs),
      decisionCode: Value(record.decisionCode?.code),
      state: record.state.code,
      attemptCount: record.attemptCount,
      lastAttemptAtUtcMs: Value(record.lastAttemptAtUtcMs),
      platformAcceptedAtUtcMs: Value(record.platformAcceptedAtUtcMs),
      lastErrorCode: Value(record.lastErrorCode),
    );
  }

  ReminderPreferences _toPreferences(db.ReminderPreference row) {
    return _validatePreferences(
      remindersEnabled: row.remindersEnabled,
      quietHoursEnabled: row.quietHoursEnabled,
      quietHoursStartMinute: row.quietHoursStartMinute,
      quietHoursEndMinute: row.quietHoursEndMinute,
      updatedAtUtcMs: row.updatedAtUtcMs,
    );
  }

  List<ReminderCheckInWindow> _toWindows(
    List<db.ReminderWindowPreference> rows,
  ) {
    if (rows.length != ReminderCheckInWindow.defaults.length) {
      throw StateError('Expected exactly four reminder window preferences.');
    }
    final Set<String> seenIds = <String>{};
    final Set<int> seenTimes = <int>{};
    final Map<String, ReminderCheckInWindow> defaultsById =
        <String, ReminderCheckInWindow>{
          for (final ReminderCheckInWindow window
              in ReminderCheckInWindow.defaults)
            window.id: window,
        };
    final List<ReminderCheckInWindow> windows = <ReminderCheckInWindow>[];
    for (final db.ReminderWindowPreference row in rows) {
      final ReminderCheckInWindow? defaultWindow = defaultsById[row.windowId];
      if (defaultWindow == null) {
        throw StateError(
          'Unknown persisted reminder window ID: ${row.windowId}',
        );
      }
      _validateMinuteOfDay(row.localMinuteOfDay);
      if (!seenIds.add(row.windowId)) {
        throw StateError(
          'Duplicate persisted reminder window ID: ${row.windowId}',
        );
      }
      if (!seenTimes.add(row.localMinuteOfDay)) {
        throw StateError('Persisted reminder window times must be unique.');
      }
      windows.add(
        ReminderCheckInWindow(
          id: row.windowId,
          localHour: row.localMinuteOfDay ~/ 60,
          localMinute: row.localMinuteOfDay % 60,
          purpose: defaultWindow.purpose,
          isEnabled: row.enabled,
        ),
      );
    }
    windows.sort((ReminderCheckInWindow first, ReminderCheckInWindow second) {
      final int firstIndex = ReminderCheckInWindow.defaults.indexWhere(
        (ReminderCheckInWindow window) => window.id == first.id,
      );
      final int secondIndex = ReminderCheckInWindow.defaults.indexWhere(
        (ReminderCheckInWindow window) => window.id == second.id,
      );
      return firstIndex.compareTo(secondIndex);
    });
    return List<ReminderCheckInWindow>.unmodifiable(windows);
  }

  domain.ReminderCheckInRecord _toRecord(db.ReminderCheckInRecord row) {
    return domain.ReminderCheckInRecord(
      localDateKey: row.localDateKey,
      windowId: row.windowId,
      windowMinuteOfDay: row.windowMinuteOfDay,
      evaluatedAtUtcMs: row.evaluatedAtUtcMs,
      opportunityExpiryUtcMs: row.opportunityExpiryUtcMs,
      catchUpUntilUtcMs: row.catchUpUntilUtcMs,
      decisionCode: domain.reminderDecisionReasonFromCode(row.decisionCode),
      state: domain.ReminderCheckInState.fromCode(row.state),
      attemptCount: row.attemptCount,
      lastAttemptAtUtcMs: row.lastAttemptAtUtcMs,
      platformAcceptedAtUtcMs: row.platformAcceptedAtUtcMs,
      lastErrorCode: row.lastErrorCode,
    );
  }

  ReminderPreferences _validatePreferences({
    required bool remindersEnabled,
    required bool quietHoursEnabled,
    required int quietHoursStartMinute,
    required int quietHoursEndMinute,
    required int updatedAtUtcMs,
  }) {
    return ReminderPreferences(
      remindersEnabled: remindersEnabled,
      quietHoursEnabled: quietHoursEnabled,
      quietHoursStartMinute: quietHoursStartMinute,
      quietHoursEndMinute: quietHoursEndMinute,
      updatedAtUtcMs: updatedAtUtcMs,
    );
  }

  ReminderCheckInWindow _defaultWindowForId(String windowId) {
    for (final ReminderCheckInWindow window in ReminderCheckInWindow.defaults) {
      if (window.id == windowId) return window;
    }
    throw ArgumentError.value(windowId, 'windowId', 'Unknown check-in window.');
  }

  void _validateOpportunityKey(String localDateKey, String windowId) {
    domain.ReminderCheckInRecord.claim(
      localDateKey: localDateKey,
      windowId: windowId,
      windowMinuteOfDay: 0,
      evaluatedAtUtcMs: 0,
    );
  }

  void _validateMinuteOfDay(int minuteOfDay) {
    if (minuteOfDay < 0 || minuteOfDay >= 24 * 60) {
      throw RangeError.range(minuteOfDay, 0, 1439, 'localMinuteOfDay');
    }
  }

  int get _nowUtcMs => DateTime.now().toUtc().millisecondsSinceEpoch;
}
