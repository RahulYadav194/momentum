class ReminderWorkAttemptTarget {
  const ReminderWorkAttemptTarget({
    required this.localDateKey,
    required this.windowId,
    required this.scheduledStartUtcMs,
    required this.originalExpiryUtcMs,
  });

  final String localDateKey;
  final String windowId;
  final int scheduledStartUtcMs;
  final int originalExpiryUtcMs;

  bool matches(ReminderWorkAttemptTarget other) =>
      localDateKey == other.localDateKey &&
      windowId == other.windowId &&
      scheduledStartUtcMs == other.scheduledStartUtcMs &&
      originalExpiryUtcMs == other.originalExpiryUtcMs;
}

enum ReminderWorkAttemptReservationStatus {
  reserved,
  alreadyInProgress,
  staleTarget,
  expired,
  exhausted,
}

class ReminderWorkAttemptReservation {
  const ReminderWorkAttemptReservation({
    required this.status,
    required this.attemptCount,
  });

  final ReminderWorkAttemptReservationStatus status;
  final int attemptCount;
}

abstract interface class ReminderWorkAttemptStore {
  Future<ReminderWorkAttemptTarget> prepareTarget({
    required String localDateKey,
    required String windowId,
    required int scheduledStartUtcMs,
    required int originalExpiryUtcMs,
    required int nowUtcMs,
  });

  Future<ReminderWorkAttemptReservation> reserveExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  });

  Future<void> finishExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  });
}
