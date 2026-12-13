import 'reminder_check_in_window.dart';

class ReminderPreferences {
  ReminderPreferences({
    required this.remindersEnabled,
    required this.quietHoursEnabled,
    required this.quietHoursStartMinute,
    required this.quietHoursEndMinute,
    required this.updatedAtUtcMs,
  }) {
    _validateMinute(quietHoursStartMinute, 'quietHoursStartMinute');
    _validateMinute(quietHoursEndMinute, 'quietHoursEndMinute');
    if (quietHoursEnabled && quietHoursStartMinute == quietHoursEndMinute) {
      throw ArgumentError(
        'Quiet-hours start and end must differ when quiet hours are enabled.',
      );
    }
  }

  final bool remindersEnabled;
  final bool quietHoursEnabled;
  final int quietHoursStartMinute;
  final int quietHoursEndMinute;
  final int updatedAtUtcMs;

  static void _validateMinute(int minute, String name) {
    if (minute < 0 || minute >= 24 * 60) {
      throw RangeError.range(minute, 0, 1439, name);
    }
  }
}

class ReminderSettingsSnapshot {
  const ReminderSettingsSnapshot({
    required this.preferences,
    required this.windows,
  });

  final ReminderPreferences preferences;
  final List<ReminderCheckInWindow> windows;
}
