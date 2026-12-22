import '../../tasks/domain/task.dart' show Task, TaskStatus;
import 'reminder_check_in_window.dart';
import 'reminder_decision.dart';

/// Evaluates whether a check-in opportunity should generate a notification.
///
/// Suppression precedence is disabled window, duplicate, quiet hours, then
/// task eligibility. Counts are calculated regardless of the suppression.
class ReminderDecisionEngine {
  const ReminderDecisionEngine();

  ReminderDecision decide({
    required DateTime now,
    required ReminderCheckInWindow window,
    required List<Task> tasks,
    required bool alreadyNotified,
    required bool quietHoursEligible,
  }) {
    int eligiblePendingTaskCount = 0;
    int completedTaskCount = 0;

    for (final Task task in tasks) {
      if (task.isArchived || task.deletedAt != null) continue;

      if (task.status == TaskStatus.pending) {
        final DateTime? plannedDate = task.plannedDate;
        if (plannedDate == null || !_isAfterLocalDate(plannedDate, now)) {
          eligiblePendingTaskCount++;
        }
      } else if (task.status == TaskStatus.completed &&
          task.plannedDate != null &&
          !_isAfterLocalDate(task.plannedDate!, now)) {
        completedTaskCount++;
      }
    }

    final ReminderDecisionReason reason;
    if (!window.isEnabled) {
      reason = ReminderDecisionReason.windowDisabled;
    } else if (alreadyNotified) {
      reason = ReminderDecisionReason.alreadyNotified;
    } else if (!quietHoursEligible) {
      reason = ReminderDecisionReason.quietHours;
    } else if (eligiblePendingTaskCount == 0) {
      reason = ReminderDecisionReason.noPendingTasks;
    } else {
      reason = ReminderDecisionReason.eligible;
    }

    return ReminderDecision(
      windowId: window.id,
      purpose: window.purpose,
      shouldNotify: reason == ReminderDecisionReason.eligible,
      reason: reason,
      eligiblePendingTaskCount: eligiblePendingTaskCount,
      completedTaskCount: completedTaskCount,
    );
  }

  bool _isAfterLocalDate(DateTime first, DateTime second) {
    final DateTime localFirst = first.toLocal();
    final DateTime localSecond = second.toLocal();
    if (localFirst.year != localSecond.year) {
      return localFirst.year > localSecond.year;
    }
    if (localFirst.month != localSecond.month) {
      return localFirst.month > localSecond.month;
    }
    return localFirst.day > localSecond.day;
  }
}
