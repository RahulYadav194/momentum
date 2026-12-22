import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/domain/reminder_catch_up_policy.dart';
import 'package:momentum/features/reminders/domain/reminder_preferences.dart';

void main() {
  const DateTime Function(DateTime) localDateTimeAt = _localDateTimeAt;

  test('limits catch-up to six hours from the original opportunity', () {
    final DateTime deadline = ReminderCatchUpPolicy.deadline(
      scheduledStartUtc: DateTime.utc(2026, 12, 6, 9),
      preferences: _preferences(),
      localDateTimeAt: localDateTimeAt,
      resolveLocalStart: _resolveLocalStart,
    );

    expect(deadline, DateTime.utc(2026, 12, 6, 15));
  });

  test('caps catch-up at the same local civil day boundary', () {
    final DateTime deadline = ReminderCatchUpPolicy.deadline(
      scheduledStartUtc: DateTime.utc(2026, 12, 6, 20),
      preferences: _preferences(),
      localDateTimeAt: localDateTimeAt,
      resolveLocalStart: _resolveLocalStart,
    );

    expect(deadline, DateTime.utc(2026, 12, 7));
  });

  test('caps catch-up at quiet-hours start', () {
    final DateTime deadline = ReminderCatchUpPolicy.deadline(
      scheduledStartUtc: DateTime.utc(2026, 12, 6, 9),
      preferences: _preferences(
        quietHoursEnabled: true,
        quietHoursStartMinute: 13 * 60,
        quietHoursEndMinute: 7 * 60,
      ),
      localDateTimeAt: localDateTimeAt,
      resolveLocalStart: _resolveLocalStart,
    );

    expect(deadline, DateTime.utc(2026, 12, 6, 13));
  });

  test('does not extend an opportunity scheduled during quiet hours', () {
    final DateTime deadline = ReminderCatchUpPolicy.deadline(
      scheduledStartUtc: DateTime.utc(2026, 12, 6, 13, 30),
      preferences: _preferences(
        quietHoursEnabled: true,
        quietHoursStartMinute: 13 * 60,
        quietHoursEndMinute: 14 * 60,
      ),
      localDateTimeAt: localDateTimeAt,
      resolveLocalStart: _resolveLocalStart,
    );

    expect(deadline, DateTime.utc(2026, 12, 6, 13, 45));
  });
}

ReminderPreferences _preferences({
  bool quietHoursEnabled = false,
  int quietHoursStartMinute = 22 * 60,
  int quietHoursEndMinute = 7 * 60,
}) => ReminderPreferences(
  remindersEnabled: true,
  quietHoursEnabled: quietHoursEnabled,
  quietHoursStartMinute: quietHoursStartMinute,
  quietHoursEndMinute: quietHoursEndMinute,
  updatedAtUtcMs: 0,
);

DateTime _localDateTimeAt(DateTime instant) => instant.toUtc();

DateTime _resolveLocalStart({
  required DateTime civilDate,
  required int minuteOfDay,
}) => DateTime.utc(
  civilDate.year,
  civilDate.month,
  civilDate.day,
  minuteOfDay ~/ 60,
  minuteOfDay % 60,
);
