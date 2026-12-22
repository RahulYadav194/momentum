enum ProgressPeriod {
  sevenDays(7),
  thirtyDays(30),
  ninetyDays(90);

  const ProgressPeriod(this.dayCount);

  final int dayCount;
}

/// A selected period represented by local calendar-day boundaries.
class ProgressDateRange {
  const ProgressDateRange._({
    required this.period,
    required this.startLocal,
    required this.endLocalExclusive,
  });

  factory ProgressDateRange.forPeriod({
    required ProgressPeriod period,
    required DateTime now,
  }) {
    final DateTime localNow = now.toLocal();
    final DateTime today = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
    );
    return ProgressDateRange._(
      period: period,
      startLocal: DateTime(
        today.year,
        today.month,
        today.day - period.dayCount + 1,
      ),
      endLocalExclusive: DateTime(today.year, today.month, today.day + 1),
    );
  }

  final ProgressPeriod period;
  final DateTime startLocal;
  final DateTime endLocalExclusive;

  DateTime get startUtc => startLocal.toUtc();
  DateTime get endUtcExclusive => endLocalExclusive.toUtc();
}
