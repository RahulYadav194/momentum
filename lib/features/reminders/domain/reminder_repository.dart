import 'reminder_check_in_record.dart';
import 'reminder_check_in_window.dart';
import 'reminder_decision.dart';
import 'reminder_preferences.dart';

abstract class ReminderRepository {
  Future<ReminderSettingsSnapshot> getSettingsSnapshot();
  Future<ReminderPreferences> getPreferences();
  Stream<ReminderPreferences> watchPreferences();
  Future<List<ReminderCheckInWindow>> getWindowPreferences();
  Stream<List<ReminderCheckInWindow>> watchWindowPreferences();

  Future<void> setRemindersEnabled(bool enabled);
  Future<void> setQuietHours({
    required bool enabled,
    required int startMinute,
    required int endMinute,
  });
  Future<void> updateWindowPreference({
    required String windowId,
    bool? enabled,
    int? localMinuteOfDay,
  });

  Future<ReminderCheckInRecord?> getCheckInRecord({
    required String localDateKey,
    required String windowId,
  });
  Future<ReminderClaimResult> claimCheckInOpportunity({
    required String localDateKey,
    required String windowId,
    required int windowMinuteOfDay,
    required int evaluatedAtUtcMs,
    int? opportunityExpiryUtcMs,
    int? catchUpUntilUtcMs,
  });
  Future<ReminderDecisionPersistenceResult> claimAndRecordDecision({
    required String localDateKey,
    required String windowId,
    required int windowMinuteOfDay,
    required int evaluatedAtUtcMs,
    int? opportunityExpiryUtcMs,
    int? catchUpUntilUtcMs,
    required ReminderDecisionReason decisionCode,
  });
  Future<ReminderCheckInRecord> updateDecision({
    required String localDateKey,
    required String windowId,
    required ReminderDecisionReason decisionCode,
  });
  Future<ReminderCheckInRecord?> claimDeliveryAttempt({
    required String localDateKey,
    required String windowId,
    required int attemptedAtUtcMs,
  });
  Future<ReminderCheckInRecord> recordAttempt({
    required String localDateKey,
    required String windowId,
    required int attemptedAtUtcMs,
  });
  Future<bool> recordDeliveryPreflightFailure({
    required String localDateKey,
    required String windowId,
    required String errorCode,
  });
  Future<ReminderCheckInRecord> recordAttemptFailure({
    required String localDateKey,
    required String windowId,
    required String? errorCode,
    required bool outcomeUnknown,
  });
  Future<ReminderCheckInRecord> recordPlatformAcceptance({
    required String localDateKey,
    required String windowId,
    required int acceptedAtUtcMs,
  });
  Future<ReminderCheckInRecord> markExpired({
    required String localDateKey,
    required String windowId,
  });
  Future<bool> tryMarkExpired({
    required String localDateKey,
    required String windowId,
  });
}
