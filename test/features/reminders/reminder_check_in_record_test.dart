import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_record.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';

void main() {
  test('rejects accepted records without an attempt', () {
    expect(
      () => _acceptedRecord(attemptCount: 0, lastAttemptAtUtcMs: null),
      throwsArgumentError,
    );
  });

  test('rejects accepted records with zero attempts', () {
    expect(
      () => _acceptedRecord(attemptCount: 0, lastAttemptAtUtcMs: 200),
      throwsArgumentError,
    );
  });

  test('rejects accepted records without an attempt timestamp', () {
    expect(
      () => _acceptedRecord(attemptCount: 1, lastAttemptAtUtcMs: null),
      throwsArgumentError,
    );
  });

  test('accepts a platform-accepted record with a recorded attempt', () {
    final ReminderCheckInRecord record = _acceptedRecord(
      attemptCount: 1,
      lastAttemptAtUtcMs: 200,
    );

    expect(record.state, ReminderCheckInState.acceptedByPlatform);
    expect(record.attemptCount, 1);
    expect(record.lastAttemptAtUtcMs, 200);
    expect(record.platformAcceptedAtUtcMs, 300);
  });
}

ReminderCheckInRecord _acceptedRecord({
  required int attemptCount,
  required int? lastAttemptAtUtcMs,
}) {
  return ReminderCheckInRecord(
    localDateKey: '2026-10-25',
    windowId: 'morning_overview',
    windowMinuteOfDay: 540,
    evaluatedAtUtcMs: 100,
    opportunityExpiryUtcMs: 200,
    decisionCode: ReminderDecisionReason.eligible,
    state: ReminderCheckInState.acceptedByPlatform,
    attemptCount: attemptCount,
    lastAttemptAtUtcMs: lastAttemptAtUtcMs,
    platformAcceptedAtUtcMs: 300,
    lastErrorCode: null,
  );
}
