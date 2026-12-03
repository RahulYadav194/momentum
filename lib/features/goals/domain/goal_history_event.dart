import 'package:momentum/core/database/tables/goal_history_events.dart'
    show GoalHistoryEventType;
import 'goal.dart' show GoalStatus;

export 'package:momentum/core/database/tables/goal_history_events.dart'
    show GoalHistoryEventType;

/// An append-only event describing a goal lifecycle transition.
class GoalHistoryEvent {
  const GoalHistoryEvent({
    required this.id,
    required this.goalId,
    required this.eventType,
    required this.occurredAt,
    this.previousStatus,
    this.newStatus,
  });

  final String id;
  final String goalId;
  final GoalHistoryEventType eventType;
  final DateTime occurredAt;
  final GoalStatus? previousStatus;
  final GoalStatus? newStatus;
}
