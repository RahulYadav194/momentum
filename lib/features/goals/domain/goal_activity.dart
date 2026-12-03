import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/tasks/domain/task_history_entry.dart';

import 'goal_history_event.dart';

/// A compact, derived item for the Goal details activity list.
class GoalActivityItem {
  const GoalActivityItem({
    required this.id,
    required this.occurredAt,
    required this.label,
    this.taskTitle,
  });

  final String id;
  final DateTime occurredAt;
  final String label;
  final String? taskTitle;
}

/// Builds recent Goal lifecycle and associated-task lifecycle activity from
/// the existing append-only history streams.
List<GoalActivityItem> buildGoalActivity({
  required String goalId,
  required Iterable<String> associatedTaskIds,
  required Iterable<GoalHistoryEvent> goalEvents,
  required Iterable<TaskHistoryEntry> taskEntries,
}) {
  final Set<String> taskIds = associatedTaskIds.toSet();
  final List<GoalActivityItem> activity = <GoalActivityItem>[];

  for (final GoalHistoryEvent event in goalEvents) {
    activity.add(
      GoalActivityItem(
        id: 'goal:${event.id}',
        occurredAt: event.occurredAt,
        label: switch (event.eventType) {
          GoalHistoryEventType.created => 'Goal created',
          GoalHistoryEventType.completed => 'Goal completed',
          GoalHistoryEventType.reopened => 'Goal reopened',
          GoalHistoryEventType.archived => 'Goal archived',
          GoalHistoryEventType.restored => 'Goal restored',
        },
      ),
    );
  }

  for (final TaskHistoryEntry entry in taskEntries) {
    final event = entry.event;
    final String? label;
    switch (event.eventType) {
      case TaskHistoryEventType.created:
        label = event.newGoalId == goalId ? 'Task added to Goal' : null;
      case TaskHistoryEventType.goalChanged:
        label = event.newGoalId == goalId
            ? 'Task added to Goal'
            : event.previousGoalId == goalId
            ? 'Task removed from Goal'
            : null;
      case TaskHistoryEventType.completed:
        label = taskIds.contains(event.taskId) ? 'Task completed' : null;
      case TaskHistoryEventType.reopened:
        label = taskIds.contains(event.taskId) ? 'Task reopened' : null;
      case TaskHistoryEventType.archived:
        label = taskIds.contains(event.taskId) ? 'Task archived' : null;
      case TaskHistoryEventType.deleted:
        label = taskIds.contains(event.taskId) ? 'Task deleted' : null;
      case TaskHistoryEventType.planned:
      case TaskHistoryEventType.rescheduled:
      case TaskHistoryEventType.deadlineChanged:
        label = null;
    }

    if (label != null) {
      activity.add(
        GoalActivityItem(
          id: 'task:${event.id}',
          occurredAt: event.occurredAt,
          label: label,
          taskTitle: entry.taskTitle,
        ),
      );
    }
  }

  activity.sort((GoalActivityItem first, GoalActivityItem second) {
    final int byTime = second.occurredAt.compareTo(first.occurredAt);
    // Same-second timestamps cannot establish chronology; IDs provide a stable order.
    return byTime != 0 ? byTime : first.id.compareTo(second.id);
  });
  return activity.take(6).toList(growable: false);
}
