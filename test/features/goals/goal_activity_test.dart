import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/goals/domain/goal_activity.dart';
import 'package:momentum/features/goals/domain/goal_history_event.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

void main() {
  final DateTime now = DateTime(2026, 11, 30);

  test(
    'combines Goal events and relevant associated-task lifecycle history',
    () {
      final List<GoalActivityItem> activity = buildGoalActivity(
        goalId: 'goal-a',
        associatedTaskIds: const <String>['retained-task'],
        goalEvents: <GoalHistoryEvent>[
          GoalHistoryEvent(
            id: 'goal-created',
            goalId: 'goal-a',
            eventType: GoalHistoryEventType.created,
            occurredAt: now,
            newStatus: GoalStatus.active,
          ),
        ],
        taskEntries: <TaskHistoryEntry>[
          TaskHistoryEntry(
            event: TaskHistoryEvent(
              id: 'task-completed',
              taskId: 'retained-task',
              eventType: TaskHistoryEventType.completed,
              occurredAt: now.add(const Duration(minutes: 1)),
            ),
            taskTitle: 'Current task title',
          ),
          TaskHistoryEntry(
            event: TaskHistoryEvent(
              id: 'unrelated-task',
              taskId: 'other-task',
              eventType: TaskHistoryEventType.completed,
              occurredAt: now.add(const Duration(minutes: 2)),
            ),
            taskTitle: 'Unrelated task',
          ),
        ],
      );

      expect(activity, hasLength(2));
      expect(activity.first.taskTitle, 'Current task title');
      expect(activity.first.label, 'Task completed');
      expect(activity.last.label, 'Goal created');
    },
  );

  test('retains Goal assignment history when a task title is unavailable', () {
    final List<GoalActivityItem> activity = buildGoalActivity(
      goalId: 'goal-a',
      associatedTaskIds: const <String>[],
      goalEvents: const <GoalHistoryEvent>[],
      taskEntries: <TaskHistoryEntry>[
        TaskHistoryEntry(
          event: TaskHistoryEvent(
            id: 'task-assigned',
            taskId: 'missing-task',
            eventType: TaskHistoryEventType.goalChanged,
            occurredAt: now,
            previousGoalId: 'goal-b',
            newGoalId: 'goal-a',
          ),
          taskTitle: null,
        ),
      ],
    );

    expect(activity, hasLength(1));
    expect(activity.single.taskTitle, isNull);
    expect(activity.single.label, 'Task added to Goal');
  });

  test(
    'orders equal timestamps deterministically without input-order dependence',
    () {
      final GoalHistoryEvent goalEvent = GoalHistoryEvent(
        id: 'goal-event',
        goalId: 'goal-a',
        eventType: GoalHistoryEventType.created,
        occurredAt: now,
        newStatus: GoalStatus.active,
      );
      final TaskHistoryEntry firstTaskEntry = TaskHistoryEntry(
        event: TaskHistoryEvent(
          id: 'a-task-event',
          taskId: 'task-a',
          eventType: TaskHistoryEventType.goalChanged,
          occurredAt: now,
          newGoalId: 'goal-a',
        ),
        taskTitle: 'A task',
      );
      final TaskHistoryEntry secondTaskEntry = TaskHistoryEntry(
        event: TaskHistoryEvent(
          id: 'z-task-event',
          taskId: 'task-z',
          eventType: TaskHistoryEventType.goalChanged,
          occurredAt: now,
          newGoalId: 'goal-a',
        ),
        taskTitle: 'Z task',
      );

      List<String> activityIds({
        required Iterable<GoalHistoryEvent> goalEvents,
        required Iterable<TaskHistoryEntry> taskEntries,
      }) {
        return buildGoalActivity(
          goalId: 'goal-a',
          associatedTaskIds: const <String>[],
          goalEvents: goalEvents,
          taskEntries: taskEntries,
        ).map((GoalActivityItem item) => item.id).toList();
      }

      expect(
        activityIds(
          goalEvents: <GoalHistoryEvent>[goalEvent],
          taskEntries: <TaskHistoryEntry>[secondTaskEntry, firstTaskEntry],
        ),
        <String>['goal:goal-event', 'task:a-task-event', 'task:z-task-event'],
      );
      expect(
        activityIds(
          goalEvents: <GoalHistoryEvent>[goalEvent],
          taskEntries: <TaskHistoryEntry>[firstTaskEntry, secondTaskEntry],
        ),
        <String>['goal:goal-event', 'task:a-task-event', 'task:z-task-event'],
      );
    },
  );

  test('six-item cap selects a deterministic subset for equal timestamps', () {
    final List<TaskHistoryEntry> entries = List<TaskHistoryEntry>.generate(
      8,
      (int index) => TaskHistoryEntry(
        event: TaskHistoryEvent(
          id: 'task-event-${index.toString().padLeft(2, '0')}',
          taskId: 'task-$index',
          eventType: TaskHistoryEventType.created,
          occurredAt: now,
          newGoalId: 'goal-a',
        ),
        taskTitle: 'Task $index',
      ),
    );

    List<String> activityIds(Iterable<TaskHistoryEntry> taskEntries) {
      return buildGoalActivity(
        goalId: 'goal-a',
        associatedTaskIds: const <String>[],
        goalEvents: const <GoalHistoryEvent>[],
        taskEntries: taskEntries,
      ).map((GoalActivityItem item) => item.id).toList();
    }

    const List<String> expectedIds = <String>[
      'task:task-event-00',
      'task:task-event-01',
      'task:task-event-02',
      'task:task-event-03',
      'task:task-event-04',
      'task:task-event-05',
    ];
    expect(activityIds(entries), expectedIds);
    expect(activityIds(entries.reversed), expectedIds);
  });
}
