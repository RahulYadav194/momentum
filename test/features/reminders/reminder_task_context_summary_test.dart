import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/domain/reminder_task_context_summary.dart';
import 'package:momentum/features/tasks/domain/task.dart';

void main() {
  final DateTime today = DateTime(2026, 12, 24, 12);

  test('separates planned today from unplanned and future-planned tasks', () {
    final ReminderTaskContextSummary summary =
        ReminderTaskContextSummary.fromTasks(
          localNow: today,
          tasks: <Task>[
            _task('today', plannedDate: DateTime(2026, 12, 24)),
            _task('unplanned'),
            _task('past-plan', plannedDate: DateTime(2026, 12, 23)),
            _task('future-plan', plannedDate: DateTime(2026, 12, 25)),
          ],
        );

    expect(summary.plannedTodayTaskCount, 1);
    expect(summary.eligiblePendingTaskCount, 3);
  });

  test('does not infer overdue status from a past planned date', () {
    final ReminderTaskContextSummary summary =
        ReminderTaskContextSummary.fromTasks(
          localNow: today,
          tasks: <Task>[
            _task('past-plan', plannedDate: DateTime(2026, 12, 23)),
          ],
        );

    expect(summary.eligiblePendingTaskCount, 1);
    expect(summary.overduePendingTaskCount, 0);
  });

  test('due-date overdue starts on the next local calendar day', () {
    final ReminderTaskContextSummary onDueDate =
        ReminderTaskContextSummary.fromTasks(
          localNow: today,
          tasks: <Task>[
            _task('due-today', dueDate: DateTime(2026, 12, 24)),
            _task('due-yesterday', dueDate: DateTime(2026, 12, 23)),
            _task('due-tomorrow', dueDate: DateTime(2026, 12, 25)),
          ],
        );
    final ReminderTaskContextSummary afterMidnight =
        ReminderTaskContextSummary.fromTasks(
          localNow: DateTime(2026, 12, 25),
          tasks: <Task>[_task('due-today', dueDate: DateTime(2026, 12, 24))],
        );

    expect(onDueDate.overduePendingTaskCount, 1);
    expect(afterMidnight.overduePendingTaskCount, 1);
  });

  test(
    'counts eligible high priority tasks without including future plans',
    () {
      final ReminderTaskContextSummary summary =
          ReminderTaskContextSummary.fromTasks(
            localNow: today,
            tasks: <Task>[
              _task('high-today', priority: TaskPriority.high),
              _task(
                'high-future',
                priority: TaskPriority.high,
                plannedDate: DateTime(2026, 12, 25),
              ),
              _task('medium-today'),
            ],
          );

      expect(summary.eligiblePendingTaskCount, 2);
      expect(summary.eligibleHighPriorityTaskCount, 1);
    },
  );

  test(
    'excludes archived, deleted and completed tasks from pending counts',
    () {
      final ReminderTaskContextSummary summary =
          ReminderTaskContextSummary.fromTasks(
            localNow: today,
            tasks: <Task>[
              _task('archived', archivedAt: DateTime(2026, 12, 24)),
              _task('deleted', deletedAt: DateTime(2026, 12, 24)),
              _task('completed', status: TaskStatus.completed),
            ],
          );

      expect(summary.plannedTodayTaskCount, 0);
      expect(summary.eligiblePendingTaskCount, 0);
      expect(summary.overduePendingTaskCount, 0);
      expect(summary.eligibleHighPriorityTaskCount, 0);
    },
  );
}

Task _task(
  String id, {
  TaskStatus status = TaskStatus.pending,
  TaskPriority priority = TaskPriority.medium,
  DateTime? plannedDate,
  DateTime? dueDate,
  DateTime? archivedAt,
  DateTime? deletedAt,
}) => Task(
  id: id,
  title: 'Private title',
  description: 'Private description',
  status: status,
  priority: priority,
  plannedDate: plannedDate,
  dueDate: dueDate,
  archivedAt: archivedAt,
  deletedAt: deletedAt,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);
