import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_window.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';
import 'package:momentum/features/reminders/domain/reminder_decision_engine.dart';
import 'package:momentum/features/tasks/domain/task.dart';

void main() {
  const ReminderDecisionEngine engine = ReminderDecisionEngine();
  final DateTime now = DateTime(2026, 12, 6, 14, 30);
  final ReminderCheckInWindow morningWindow =
      ReminderCheckInWindow.defaults.first;

  group('default check-in windows', () {
    test('provide four stable local wall-clock opportunities and purposes', () {
      expect(
        ReminderCheckInWindow.defaults
            .map(
              (ReminderCheckInWindow window) => (
                window.id,
                window.localHour,
                window.localMinute,
                window.purpose,
              ),
            )
            .toList(),
        <(String, int, int, ReminderCheckInPurpose)>[
          ('morning_overview', 9, 0, ReminderCheckInPurpose.morningOverview),
          (
            'afternoon_progress',
            14,
            0,
            ReminderCheckInPurpose.afternoonProgress,
          ),
          ('evening_progress', 18, 0, ReminderCheckInPurpose.eveningProgress),
          ('day_wrap_up', 22, 0, ReminderCheckInPurpose.dayWrapUp),
        ],
      );
      expect(
        ReminderCheckInWindow.defaults.every(
          (ReminderCheckInWindow window) => window.isEnabled,
        ),
        isTrue,
      );
    });

    test('preserve each opportunity purpose in the decision', () {
      final Task task = makeTask(
        id: 'pending',
        plannedDate: DateTime(2026, 12, 6),
      );

      for (final ReminderCheckInWindow window
          in ReminderCheckInWindow.defaults) {
        final ReminderDecision decision = engine.decide(
          now: now,
          window: window,
          tasks: <Task>[task],
          alreadyNotified: false,
          quietHoursEligible: true,
        );

        expect(decision.shouldNotify, isTrue);
        expect(decision.windowId, window.id);
        expect(decision.purpose, window.purpose);
      }
    });
  });

  test('counts pending tasks planned for the local calendar day', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[
        makeTask(id: 'morning-plan', plannedDate: DateTime(2026, 12, 6, 0, 0)),
        makeTask(id: 'late-plan', plannedDate: DateTime(2026, 12, 6, 23, 59)),
      ],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isTrue);
    expect(decision.reason, ReminderDecisionReason.eligible);
    expect(decision.reasonCode, 'eligible');
    expect(decision.eligiblePendingTaskCount, 2);
    expect(decision.completedTaskCount, 0);
  });

  test('does not notify when there are no qualifying pending tasks', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: const <Task>[],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isFalse);
    expect(decision.reason, ReminderDecisionReason.noPendingTasks);
    expect(decision.reasonCode, 'no_pending_tasks');
    expect(decision.eligiblePendingTaskCount, 0);
  });

  test('completed tasks planned today do not count as pending', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[
        makeTask(
          id: 'done',
          status: TaskStatus.completed,
          plannedDate: DateTime(2026, 12, 6),
        ),
      ],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isFalse);
    expect(decision.reason, ReminderDecisionReason.noPendingTasks);
    expect(decision.eligiblePendingTaskCount, 0);
    expect(decision.completedTaskCount, 1);
  });

  test('reports both pending and completed planned tasks', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[
        makeTask(id: 'pending', plannedDate: DateTime(2026, 12, 6)),
        makeTask(
          id: 'completed',
          status: TaskStatus.completed,
          plannedDate: DateTime(2026, 12, 6),
        ),
      ],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isTrue);
    expect(decision.eligiblePendingTaskCount, 1);
    expect(decision.completedTaskCount, 1);
  });

  test('excludes archived tasks from both counts', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[
        makeTask(
          id: 'archived-pending',
          plannedDate: DateTime(2026, 12, 6),
          archivedAt: DateTime(2026, 12, 5),
        ),
        makeTask(
          id: 'archived-completed',
          status: TaskStatus.completed,
          plannedDate: DateTime(2026, 12, 6),
          archivedAt: DateTime(2026, 12, 5),
        ),
      ],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isFalse);
    expect(decision.eligiblePendingTaskCount, 0);
    expect(decision.completedTaskCount, 0);
  });

  test('excludes soft-deleted tasks from both counts', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[
        makeTask(
          id: 'deleted-pending',
          plannedDate: DateTime(2026, 12, 6),
          deletedAt: DateTime(2026, 12, 5),
        ),
        makeTask(
          id: 'deleted-completed',
          status: TaskStatus.completed,
          plannedDate: DateTime(2026, 12, 6),
          deletedAt: DateTime(2026, 12, 5),
        ),
      ],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isFalse);
    expect(decision.eligiblePendingTaskCount, 0);
    expect(decision.completedTaskCount, 0);
  });

  test('includes overdue tasks but excludes future-planned tasks', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[
        makeTask(id: 'yesterday', plannedDate: DateTime(2026, 12, 5)),
        makeTask(id: 'tomorrow', plannedDate: DateTime(2026, 12, 7)),
      ],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isTrue);
    expect(decision.eligiblePendingTaskCount, 1);
  });

  test(
    'counts unplanned pending tasks without using due date as eligibility',
    () {
      final ReminderDecision decision = engine.decide(
        now: now,
        window: morningWindow,
        tasks: <Task>[
          makeTask(id: 'due-today', dueDate: DateTime(2026, 12, 6)),
        ],
        alreadyNotified: false,
        quietHoursEligible: true,
      );

      expect(decision.shouldNotify, isTrue);
      expect(decision.reason, ReminderDecisionReason.eligible);
      expect(decision.eligiblePendingTaskCount, 1);
    },
  );

  test('suppresses an already notified check-in', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[
        makeTask(id: 'pending', plannedDate: DateTime(2026, 12, 6)),
      ],
      alreadyNotified: true,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isFalse);
    expect(decision.reason, ReminderDecisionReason.alreadyNotified);
    expect(decision.reasonCode, 'already_notified');
    expect(decision.eligiblePendingTaskCount, 1);
  });

  test('suppresses a disabled window', () {
    final ReminderCheckInWindow disabledWindow = ReminderCheckInWindow(
      id: morningWindow.id,
      localHour: morningWindow.localHour,
      localMinute: morningWindow.localMinute,
      purpose: morningWindow.purpose,
      isEnabled: false,
    );
    final ReminderDecision decision = engine.decide(
      now: now,
      window: disabledWindow,
      tasks: <Task>[
        makeTask(id: 'pending', plannedDate: DateTime(2026, 12, 6)),
      ],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(decision.shouldNotify, isFalse);
    expect(decision.reason, ReminderDecisionReason.windowDisabled);
    expect(decision.reasonCode, 'window_disabled');
  });

  test('suppresses a window that is not quiet-hours eligible', () {
    final ReminderDecision decision = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[
        makeTask(id: 'pending', plannedDate: DateTime(2026, 12, 6)),
      ],
      alreadyNotified: false,
      quietHoursEligible: false,
    );

    expect(decision.shouldNotify, isFalse);
    expect(decision.reason, ReminderDecisionReason.quietHours);
    expect(decision.reasonCode, 'quiet_hours');
  });

  test('includes overdue tasks when the local civil date advances', () {
    final ReminderDecision atMidnight = engine.decide(
      now: DateTime(2026, 12, 7),
      window: morningWindow,
      tasks: <Task>[
        makeTask(id: 'today', plannedDate: DateTime(2026, 12, 7, 23, 59)),
        makeTask(id: 'yesterday', plannedDate: DateTime(2026, 12, 6, 23, 59)),
      ],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(atMidnight.shouldNotify, isTrue);
    expect(atMidnight.eligiblePendingTaskCount, 2);
  });

  test('returns an equal decision for identical inputs', () {
    final List<Task> tasks = <Task>[
      makeTask(id: 'pending', plannedDate: DateTime(2026, 12, 6)),
    ];

    final ReminderDecision first = engine.decide(
      now: now,
      window: morningWindow,
      tasks: tasks,
      alreadyNotified: false,
      quietHoursEligible: true,
    );
    final ReminderDecision second = engine.decide(
      now: now,
      window: morningWindow,
      tasks: tasks,
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(second, first);
  });

  test('task snapshot order does not change the decision', () {
    final Task pending = makeTask(
      id: 'pending',
      plannedDate: DateTime(2026, 12, 6),
    );
    final Task completed = makeTask(
      id: 'completed',
      status: TaskStatus.completed,
      plannedDate: DateTime(2026, 12, 6),
    );
    final Task archived = makeTask(
      id: 'archived',
      plannedDate: DateTime(2026, 12, 6),
      archivedAt: DateTime(2026, 12, 5),
    );

    final ReminderDecision first = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[pending, completed, archived],
      alreadyNotified: false,
      quietHoursEligible: true,
    );
    final ReminderDecision reordered = engine.decide(
      now: now,
      window: morningWindow,
      tasks: <Task>[archived, pending, completed],
      alreadyNotified: false,
      quietHoursEligible: true,
    );

    expect(reordered, first);
  });
}

Task makeTask({
  required String id,
  TaskStatus status = TaskStatus.pending,
  DateTime? plannedDate,
  DateTime? dueDate,
  DateTime? archivedAt,
  DateTime? deletedAt,
}) => Task(
  id: id,
  title: id,
  status: status,
  priority: TaskPriority.medium,
  plannedDate: plannedDate,
  dueDate: dueDate,
  archivedAt: archivedAt,
  deletedAt: deletedAt,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);
