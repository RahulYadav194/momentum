class ReminderWorkAttemptTarget {
  const ReminderWorkAttemptTarget({
    required this.localDateKey,
    required this.windowId,
    required this.scheduledStartUtcMs,
    required this.originalExpiryUtcMs,
    this.catchUpUntilUtcMs,
  });

  final String localDateKey;
  final String windowId;
  final int scheduledStartUtcMs;
  final int originalExpiryUtcMs;
  final int? catchUpUntilUtcMs;

  int get effectiveCatchUpUntilUtcMs {
    final int? deadline = catchUpUntilUtcMs;
    return deadline != null && deadline > originalExpiryUtcMs
        ? deadline
        : originalExpiryUtcMs;
  }

  bool hasSameOpportunity(ReminderWorkAttemptTarget other) =>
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
  coalesced,
  alreadyProcessed,
}

enum ReminderOpportunityState {
  pending,
  eligible,
  claimed,
  submitting,
  platformAccepted,
  submissionFailed,
  outcomeUnknown,
  permanentlySkipped,
  expired,
  superseded,
}

class ReminderCoalescedOpportunity {
  const ReminderCoalescedOpportunity({
    required this.windowId,
    required this.scheduledStartUtcMs,
    required this.originalExpiryUtcMs,
    required this.catchUpUntilUtcMs,
  });

  final String windowId;
  final int scheduledStartUtcMs;
  final int originalExpiryUtcMs;
  final int? catchUpUntilUtcMs;
}

class ReminderWorkAttemptReservation {
  const ReminderWorkAttemptReservation({
    required this.status,
    required this.attemptCount,
    this.target,
    this.coalescedIntoWindowId,
    this.coalescedOpportunities = const <ReminderCoalescedOpportunity>[],
  });

  final ReminderWorkAttemptReservationStatus status;
  final int attemptCount;
  final ReminderWorkAttemptTarget? target;
  final String? coalescedIntoWindowId;
  final List<ReminderCoalescedOpportunity> coalescedOpportunities;
}

abstract interface class ReminderWorkAttemptStore {
  Future<ReminderOpportunityState?> getOpportunityState({
    required String localDateKey,
    required String windowId,
  });

  Future<ReminderWorkAttemptTarget> prepareTarget({
    required String localDateKey,
    required String windowId,
    required int scheduledStartUtcMs,
    required int originalExpiryUtcMs,
    int? catchUpUntilUtcMs,
    required int nowUtcMs,
  });

  Future<ReminderWorkAttemptReservation> reserveExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  });

  Future<void> setOpportunityState({
    required ReminderWorkAttemptTarget target,
    required ReminderOpportunityState state,
    required int nowUtcMs,
    String? coalescedIntoWindowId,
  });

  Future<void> finishExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  });
}
