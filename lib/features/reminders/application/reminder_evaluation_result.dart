import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_check_in_window.dart';
import '../domain/reminder_decision.dart';

enum ReminderEvaluationOutcome {
  globalDisabled,
  notDue,
  outsideGracePeriod,
  windowDisabled,
  evaluated,
  duplicate,
  recoveredProvisional,
  ambiguousPersistence,
  unresolved,
  skipped,
  error,
}

class ReminderEvaluationItem {
  const ReminderEvaluationItem({
    required this.outcome,
    this.window,
    this.record,
    this.decisionReason,
    this.eligiblePendingTaskCount,
    this.error,
    this.safeToRetry = false,
    this.retryUntilUtc,
  });

  final ReminderEvaluationOutcome outcome;
  final ReminderCheckInWindow? window;
  final ReminderCheckInRecord? record;
  final ReminderDecisionReason? decisionReason;
  final int? eligiblePendingTaskCount;
  final Object? error;
  final bool safeToRetry;
  final DateTime? retryUntilUtc;
}

class ReminderEvaluationResult {
  const ReminderEvaluationResult({
    required this.timezoneIdentifier,
    required this.localDateKey,
    required this.items,
  });

  final String timezoneIdentifier;
  final String localDateKey;
  final List<ReminderEvaluationItem> items;

  bool get hasError => items.any(
    (ReminderEvaluationItem item) =>
        item.outcome == ReminderEvaluationOutcome.error ||
        item.outcome == ReminderEvaluationOutcome.ambiguousPersistence ||
        item.outcome == ReminderEvaluationOutcome.unresolved,
  );
}
