import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/data/iana_timezone_resolver.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('DST gap resolves to the first valid instant after the gap', () {
    final tz.Location location = tz.getLocation('America/New_York');
    final snapshot = TimezoneIanaSnapshot(location);

    final resolved = snapshot.resolveLocalStart(
      civilDate: DateTime(2026, 3, 8),
      minuteOfDay: 150,
    );

    expect(resolved.toUtc(), DateTime.utc(2026, 3, 8, 7, 0));
  });

  test('repeated DST time resolves only the first occurrence', () {
    final tz.Location location = tz.getLocation('America/New_York');
    final snapshot = TimezoneIanaSnapshot(location);

    final resolved = snapshot.resolveLocalStart(
      civilDate: DateTime(2026, 11, 1),
      minuteOfDay: 90,
    );

    expect(resolved.toUtc(), DateTime.utc(2026, 11, 1, 5, 30));
  });

  test('ordinary and local-date resolution use IANA wall time', () {
    final tz.Location location = tz.getLocation('Europe/London');
    final snapshot = TimezoneIanaSnapshot(location);

    final resolved = snapshot.resolveLocalStart(
      civilDate: DateTime(2026, 12, 6),
      minuteOfDay: 540,
    );
    final local = snapshot.localDateTimeAt(resolved);

    expect(local, DateTime(2026, 12, 6, 9, 0));
  });

  test('abbreviations and unknown identifiers fail explicitly', () {
    expect(
      () => TimezoneIanaSnapshot.fromIdentifier('EST'),
      throwsArgumentError,
    );
    expect(
      () => TimezoneIanaSnapshot.fromIdentifier('Invalid/Timezone'),
      throwsStateError,
    );
  });
}
