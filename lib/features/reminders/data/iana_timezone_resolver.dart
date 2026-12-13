import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../application/reminder_evaluation_coordinator.dart';

class DeviceIanaTimezoneResolver implements IanaTimezoneResolver {
  DeviceIanaTimezoneResolver();

  static bool _initialized = false;

  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async {
    if (!_initialized) {
      tzdata.initializeTimeZones();
      _initialized = true;
    }

    final TimezoneInfo timezoneInfo = await FlutterTimezone.getLocalTimezone();
    return TimezoneIanaSnapshot.fromIdentifier(timezoneInfo.identifier);
  }
}

class TimezoneIanaSnapshot implements IanaReminderTimezoneSnapshot {
  TimezoneIanaSnapshot(this._location);

  factory TimezoneIanaSnapshot.fromIdentifier(String value) {
    final String identifier = value.trim();
    if (identifier.isEmpty ||
        (!identifier.contains('/') &&
            identifier != 'UTC' &&
            !identifier.startsWith('Etc/'))) {
      throw ArgumentError(
        'Unable to resolve a reliable IANA timezone identifier.',
      );
    }

    try {
      return TimezoneIanaSnapshot(tz.getLocation(identifier));
    } catch (error) {
      throw StateError('Unable to resolve IANA timezone $identifier.');
    }
  }

  final tz.Location _location;

  @override
  String get identifier => _location.name;

  @override
  DateTime localDateTimeAt(DateTime instant) {
    final tz.TZDateTime local = tz.TZDateTime.fromMillisecondsSinceEpoch(
      _location,
      instant.toUtc().millisecondsSinceEpoch,
    );
    return DateTime(
      local.year,
      local.month,
      local.day,
      local.hour,
      local.minute,
      local.second,
      local.millisecond,
      local.microsecond,
    );
  }

  @override
  DateTime resolveLocalStart({
    required DateTime civilDate,
    required int minuteOfDay,
  }) {
    final int hour = minuteOfDay ~/ 60;
    final int minute = minuteOfDay % 60;
    final tz.TZDateTime candidate = tz.TZDateTime(
      _location,
      civilDate.year,
      civilDate.month,
      civilDate.day,
      hour,
      minute,
    );
    final int candidateUtcMs = candidate.toUtc().millisecondsSinceEpoch;
    final int scanStartUtcMs =
        candidateUtcMs - const Duration(hours: 26).inMilliseconds;
    final int scanEndUtcMs =
        candidateUtcMs + const Duration(hours: 26).inMilliseconds;

    int? firstExactUtcMs;
    for (
      int utcMs = scanStartUtcMs;
      utcMs <= scanEndUtcMs;
      utcMs += 60 * 1000
    ) {
      final tz.TZDateTime local = tz.TZDateTime.fromMillisecondsSinceEpoch(
        _location,
        utcMs,
      );
      if (local.year == civilDate.year &&
          local.month == civilDate.month &&
          local.day == civilDate.day &&
          local.hour == hour &&
          local.minute == minute) {
        firstExactUtcMs = utcMs;
        break;
      }
    }

    int? firstPostGapUtcMs;
    if (firstExactUtcMs == null) {
      for (
        int utcMs = scanStartUtcMs;
        utcMs <= scanEndUtcMs;
        utcMs += 60 * 1000
      ) {
        final tz.TZDateTime local = tz.TZDateTime.fromMillisecondsSinceEpoch(
          _location,
          utcMs,
        );
        final int localMinute = local.hour * 60 + local.minute;
        if (local.year == civilDate.year &&
            local.month == civilDate.month &&
            local.day == civilDate.day &&
            localMinute >= minuteOfDay) {
          firstPostGapUtcMs = utcMs;
          break;
        }
      }
    }

    final int resolvedUtcMs =
        firstExactUtcMs ?? firstPostGapUtcMs ?? candidateUtcMs;
    return DateTime.fromMillisecondsSinceEpoch(resolvedUtcMs, isUtc: true);
  }
}
