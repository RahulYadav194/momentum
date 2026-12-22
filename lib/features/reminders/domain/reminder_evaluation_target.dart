import 'reminder_check_in_window.dart';

class ReminderEvaluationTarget {
  ReminderEvaluationTarget({
    required this.localDateKey,
    required this.windowId,
    this.scheduledStartUtcMs,
    this.originalExpiryUtcMs,
    this.catchUpUntilUtcMs,
  }) {
    if (!_isCanonicalDateKey(localDateKey)) {
      throw ArgumentError.value(
        localDateKey,
        'localDateKey',
        'Must be a valid YYYY-MM-DD civil date.',
      );
    }
    if (!ReminderCheckInWindow.defaults.any(
      (ReminderCheckInWindow window) => window.id == windowId,
    )) {
      throw ArgumentError.value(
        windowId,
        'windowId',
        'Unknown check-in window.',
      );
    }
    if ((scheduledStartUtcMs == null) != (originalExpiryUtcMs == null) ||
        (scheduledStartUtcMs != null &&
            (originalExpiryUtcMs! <= scheduledStartUtcMs! ||
                originalExpiryUtcMs! - scheduledStartUtcMs! !=
                    const Duration(minutes: 15).inMilliseconds))) {
      throw ArgumentError(
        'A scheduled reminder target must have its original grace interval.',
      );
    }
    if (catchUpUntilUtcMs != null &&
        (scheduledStartUtcMs == null ||
            catchUpUntilUtcMs! < scheduledStartUtcMs! ||
            catchUpUntilUtcMs! - scheduledStartUtcMs! >
                const Duration(hours: 6).inMilliseconds)) {
      throw ArgumentError(
        'A reminder catch-up deadline must be within six hours of its '
        'scheduled start.',
      );
    }
  }

  final String localDateKey;
  final String windowId;
  final int? scheduledStartUtcMs;
  final int? originalExpiryUtcMs;
  final int? catchUpUntilUtcMs;

  static String dateKeyFor(DateTime localDateTime) =>
      '${localDateTime.year.toString().padLeft(4, '0')}-'
      '${localDateTime.month.toString().padLeft(2, '0')}-'
      '${localDateTime.day.toString().padLeft(2, '0')}';

  static bool _isCanonicalDateKey(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      return false;
    }
    final List<int> parts = value.split('-').map(int.parse).toList();
    final DateTime date = DateTime.utc(parts[0], parts[1], parts[2]);
    return date.year == parts[0] &&
        date.month == parts[1] &&
        date.day == parts[2];
  }
}
