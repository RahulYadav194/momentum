enum ReminderCheckInPurpose {
  morningOverview,
  afternoonProgress,
  eveningProgress,
  dayWrapUp,
}

/// A reminder opportunity expressed as a local wall-clock time.
class ReminderCheckInWindow {
  const ReminderCheckInWindow({
    required this.id,
    required this.localHour,
    required this.localMinute,
    required this.purpose,
    this.isEnabled = true,
  }) : assert(localHour >= 0 && localHour < 24),
       assert(localMinute >= 0 && localMinute < 60);

  final String id;
  final int localHour;
  final int localMinute;
  final ReminderCheckInPurpose purpose;
  final bool isEnabled;

  static const List<ReminderCheckInWindow> defaults = <ReminderCheckInWindow>[
    ReminderCheckInWindow(
      id: 'morning_overview',
      localHour: 9,
      localMinute: 0,
      purpose: ReminderCheckInPurpose.morningOverview,
    ),
    ReminderCheckInWindow(
      id: 'afternoon_progress',
      localHour: 14,
      localMinute: 0,
      purpose: ReminderCheckInPurpose.afternoonProgress,
    ),
    ReminderCheckInWindow(
      id: 'evening_progress',
      localHour: 18,
      localMinute: 0,
      purpose: ReminderCheckInPurpose.eveningProgress,
    ),
    ReminderCheckInWindow(
      id: 'day_wrap_up',
      localHour: 22,
      localMinute: 0,
      purpose: ReminderCheckInPurpose.dayWrapUp,
    ),
  ];
}
