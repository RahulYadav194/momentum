import 'reminder_preferences.dart';

class ReminderCatchUpPolicy {
  const ReminderCatchUpPolicy._();

  static const Duration maximumDelay = Duration(hours: 6);

  static DateTime deadline({
    required DateTime scheduledStartUtc,
    required ReminderPreferences preferences,
    required DateTime Function(DateTime instant) localDateTimeAt,
    required DateTime Function({
      required DateTime civilDate,
      required int minuteOfDay,
    })
    resolveLocalStart,
  }) {
    final DateTime startUtc = scheduledStartUtc.toUtc();
    final DateTime localStart = localDateTimeAt(startUtc);
    final DateTime nextCivilDate = DateTime.utc(
      localStart.year,
      localStart.month,
      localStart.day + 1,
    );
    DateTime deadlineUtc = startUtc.add(maximumDelay);
    final DateTime dayEndUtc = resolveLocalStart(
      civilDate: nextCivilDate,
      minuteOfDay: 0,
    ).toUtc();
    if (dayEndUtc.isBefore(deadlineUtc)) {
      deadlineUtc = dayEndUtc;
    }

    if (!preferences.quietHoursEnabled) return deadlineUtc;

    final int startMinute = preferences.quietHoursStartMinute;
    final int endMinute = preferences.quietHoursEndMinute;
    final int scheduledMinute = localStart.hour * 60 + localStart.minute;
    if (startMinute == endMinute) return deadlineUtc;

    final bool startsDuringQuietHours = startMinute > endMinute
        ? scheduledMinute >= startMinute || scheduledMinute < endMinute
        : scheduledMinute >= startMinute && scheduledMinute < endMinute;
    if (startsDuringQuietHours) {
      return startUtc.add(const Duration(minutes: 15));
    }

    if (startMinute > endMinute && scheduledMinute < startMinute) {
      final DateTime quietStartUtc = resolveLocalStart(
        civilDate: DateTime.utc(
          localStart.year,
          localStart.month,
          localStart.day,
        ),
        minuteOfDay: startMinute,
      ).toUtc();
      if (quietStartUtc.isAfter(startUtc) &&
          quietStartUtc.isBefore(deadlineUtc)) {
        deadlineUtc = quietStartUtc;
      }
    } else if (startMinute < endMinute && scheduledMinute < startMinute) {
      final DateTime quietStartUtc = resolveLocalStart(
        civilDate: DateTime.utc(
          localStart.year,
          localStart.month,
          localStart.day,
        ),
        minuteOfDay: startMinute,
      ).toUtc();
      if (quietStartUtc.isAfter(startUtc) &&
          quietStartUtc.isBefore(deadlineUtc)) {
        deadlineUtc = quietStartUtc;
      }
    }

    return deadlineUtc;
  }

  static bool isQuietHoursEligible({
    required ReminderPreferences preferences,
    required int localMinute,
  }) {
    if (!preferences.quietHoursEnabled) return true;
    final int start = preferences.quietHoursStartMinute;
    final int end = preferences.quietHoursEndMinute;
    if (start == end) return true;
    if (start > end) {
      return localMinute >= end && localMinute < start;
    }
    return localMinute < start || localMinute >= end;
  }
}
