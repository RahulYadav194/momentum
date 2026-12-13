import 'reminder_check_in_window.dart';

enum ReminderDecisionReason {
  eligible('eligible'),
  noPendingTasks('no_pending_tasks'),
  windowDisabled('window_disabled'),
  alreadyNotified('already_notified'),
  quietHours('quiet_hours');

  const ReminderDecisionReason(this.code);

  final String code;
}

/// The result of evaluating one check-in opportunity against a task snapshot.
class ReminderDecision {
  const ReminderDecision({
    required this.windowId,
    required this.purpose,
    required this.shouldNotify,
    required this.reason,
    required this.eligiblePendingTaskCount,
    required this.completedTaskCount,
  });

  final String windowId;
  final ReminderCheckInPurpose purpose;
  final bool shouldNotify;
  final ReminderDecisionReason reason;
  final int eligiblePendingTaskCount;
  final int completedTaskCount;

  String get reasonCode => reason.code;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReminderDecision &&
          windowId == other.windowId &&
          purpose == other.purpose &&
          shouldNotify == other.shouldNotify &&
          reason == other.reason &&
          eligiblePendingTaskCount == other.eligiblePendingTaskCount &&
          completedTaskCount == other.completedTaskCount;

  @override
  int get hashCode => Object.hash(
    windowId,
    purpose,
    shouldNotify,
    reason,
    eligiblePendingTaskCount,
    completedTaskCount,
  );
}
