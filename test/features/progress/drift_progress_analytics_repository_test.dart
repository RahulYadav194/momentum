import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart' as db;
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/progress/data/drift_progress_analytics_repository.dart';
import 'package:momentum/features/progress/domain/progress_analytics.dart';
import 'package:momentum/features/progress/domain/progress_period.dart';
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late db.AppDatabase database;
  late DriftTaskRepository taskRepository;
  late DriftProgressAnalyticsRepository repository;

  setUp(() {
    database = db.AppDatabase(NativeDatabase.memory());
    taskRepository = DriftTaskRepository(database);
    repository = DriftProgressAnalyticsRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> insertEvent({
    required String id,
    required String taskId,
    required TaskHistoryEventType type,
    required DateTime occurredAt,
  }) async {
    await database
        .into(database.taskHistoryEvents)
        .insert(
          db.TaskHistoryEventsCompanion.insert(
            id: id,
            taskId: taskId,
            eventType: type,
            occurredAt: occurredAt,
          ),
        );
  }

  test(
    'completion query includes local midnight and excludes end boundary',
    () async {
      final DateTime now = DateTime(2026, 12, 22, 15);
      final ProgressDateRange range = ProgressDateRange.forPeriod(
        period: ProgressPeriod.sevenDays,
        now: now,
      );
      await insertEvent(
        id: 'before-range',
        taskId: 'before',
        type: TaskHistoryEventType.completed,
        occurredAt: range.startLocal.subtract(const Duration(seconds: 1)),
      );
      await insertEvent(
        id: 'at-local-midnight',
        taskId: 'midnight',
        type: TaskHistoryEventType.completed,
        occurredAt: range.startLocal,
      );
      await insertEvent(
        id: 'within-range',
        taskId: 'within',
        type: TaskHistoryEventType.completed,
        occurredAt: DateTime(2026, 12, 22, 23, 59),
      );
      await insertEvent(
        id: 'at-end-boundary',
        taskId: 'end',
        type: TaskHistoryEventType.completed,
        occurredAt: range.endLocalExclusive,
      );

      final List<TaskHistoryEvent> events = await repository
          .watchCompletions(range)
          .first;

      expect(events.map((TaskHistoryEvent event) => event.id), <String>[
        'at-local-midnight',
        'within-range',
      ]);
      expect(range.startUtc, range.startLocal.toUtc());
      expect(range.endUtcExclusive, range.endLocalExclusive.toUtc());
    },
  );

  test(
    'completions remain countable after archive; pending excludes deleted',
    () async {
      final Task activePending = await taskRepository.create(
        const TaskDraft(title: 'Pending'),
      );
      final Task deletedPending = await taskRepository.create(
        const TaskDraft(title: 'Deleted'),
      );
      await taskRepository.delete(deletedPending.id);

      final Task completed = await taskRepository.create(
        const TaskDraft(title: 'Archived completion'),
      );
      await taskRepository.complete(completed.id);
      await taskRepository.archive(completed.id);

      expect(await repository.watchPendingTaskCount().first, 1);
      final DateTime now = DateTime.now();
      final ProgressDateRange range = ProgressDateRange.forPeriod(
        period: ProgressPeriod.sevenDays,
        now: now,
      );
      final List<TaskHistoryEvent> completions = await repository
          .watchCompletions(range)
          .first;

      expect(completions, hasLength(1));
      expect(completions.single.taskId, completed.id);
      expect(completions.single.eventType, TaskHistoryEventType.completed);
      expect(activePending.status.name, 'pending');
    },
  );

  test('pending count excludes archived and soft-deleted rows', () async {
    final Task deleted = await taskRepository.create(
      const TaskDraft(title: 'Deleted pending'),
    );
    await taskRepository.delete(deleted.id);

    final Task archived = await taskRepository.create(
      const TaskDraft(title: 'Archived'),
    );
    await taskRepository.complete(archived.id);
    await taskRepository.archive(archived.id);

    await taskRepository.create(const TaskDraft(title: 'Still pending'));

    expect(await repository.watchPendingTaskCount().first, 1);
  });

  test(
    'recent activity filters, orders deterministically, and applies limit',
    () async {
      final Task task = await taskRepository.create(
        const TaskDraft(title: 'Current title'),
      );
      final DateTime now = task.createdAt;
      await insertEvent(
        id: 'old-created',
        taskId: task.id,
        type: TaskHistoryEventType.created,
        occurredAt: now.add(const Duration(days: 1)),
      );
      await insertEvent(
        id: 'z-created',
        taskId: task.id,
        type: TaskHistoryEventType.created,
        occurredAt: now.add(const Duration(days: 3)),
      );
      await insertEvent(
        id: 'b-completed',
        taskId: task.id,
        type: TaskHistoryEventType.completed,
        occurredAt: now.add(const Duration(days: 3)),
      );
      await insertEvent(
        id: 'reopened',
        taskId: task.id,
        type: TaskHistoryEventType.reopened,
        occurredAt: now.add(const Duration(days: 2)),
      );
      await insertEvent(
        id: 'deleted',
        taskId: task.id,
        type: TaskHistoryEventType.deleted,
        occurredAt: now.add(const Duration(days: 4)),
      );

      final List<TaskHistoryEntry> recent = await repository
          .watchRecentActivity(limit: 3)
          .first;

      expect(recent.map((TaskHistoryEntry entry) => entry.event.id), <String>[
        'z-created',
        'b-completed',
        'reopened',
      ]);
      expect(
        recent.map((TaskHistoryEntry entry) => entry.event.eventType),
        <TaskHistoryEventType>[
          TaskHistoryEventType.created,
          TaskHistoryEventType.completed,
          TaskHistoryEventType.reopened,
        ],
      );
      expect(recent, hasLength(3));
      expect(recent.first.taskTitle, 'Current title');
      expect(
        () => repository.watchRecentActivity(limit: 0),
        throwsArgumentError,
      );
    },
  );

  test(
    'repeated completion and reopen cycles remain distinct events',
    () async {
      final Task task = await taskRepository.create(
        const TaskDraft(title: 'Repeat completion'),
      );
      await taskRepository.complete(task.id);
      await taskRepository.reopen(task.id);
      await taskRepository.complete(task.id);

      final ProgressDateRange range = ProgressDateRange.forPeriod(
        period: ProgressPeriod.sevenDays,
        now: DateTime.now(),
      );
      final List<TaskHistoryEvent> events = await repository
          .watchCompletions(range)
          .first;

      expect(events, hasLength(2));
      final ProgressAnalyticsData data = ProgressAnalyticsData.fromEvents(
        dateRange: range,
        completionEvents: events,
        pendingTaskCount: 0,
        currentStreak: 1,
        recentActivity: const [],
        activeGoals: const [],
      );
      expect(data.uniqueCompletedTaskCount, 1);
      expect(
        data.dailyActivity.fold<int>(
          0,
          (int total, ProgressDailyActivity day) => total + day.completions,
        ),
        2,
      );
    },
  );

  test('current streak scans backward in bounded local-date batches', () async {
    final DateTime now = DateTime(2026, 12, 22, 15);
    for (int daysAgo = 1; daysAgo <= 35; daysAgo++) {
      final DateTime day = DateTime(now.year, now.month, now.day - daysAgo, 12);
      await insertEvent(
        id: 'completion-$daysAgo',
        taskId: 'task-$daysAgo',
        type: TaskHistoryEventType.completed,
        occurredAt: day,
      );
    }

    expect(await repository.watchCurrentStreak(now: now).first, 35);
  });

  test('current streak breaks at the first inactive date', () async {
    final DateTime now = DateTime(2026, 12, 22, 15);
    await insertEvent(
      id: 'today',
      taskId: 'today',
      type: TaskHistoryEventType.completed,
      occurredAt: now,
    );
    await insertEvent(
      id: 'two-days-ago',
      taskId: 'two-days-ago',
      type: TaskHistoryEventType.completed,
      occurredAt: DateTime(now.year, now.month, now.day - 2, 12),
    );

    expect(await repository.watchCurrentStreak(now: now).first, 1);
  });
}
