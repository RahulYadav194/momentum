import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/core/theme/app_theme.dart';
import 'package:momentum/features/goals/data/goal_providers.dart';
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/goals/domain/goal_progress.dart';
import 'package:momentum/features/progress/data/progress_providers.dart';
import 'package:momentum/features/progress/domain/progress_analytics.dart';
import 'package:momentum/features/progress/domain/progress_analytics_repository.dart';
import 'package:momentum/features/progress/domain/progress_period.dart';
import 'package:momentum/features/progress/progress_page.dart';
import 'package:momentum/features/tasks/data/task_providers.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime now = DateTime(2026, 12, 22, 15);

  Future<void> pumpProgress(
    WidgetTester tester, {
    required AsyncValue<ProgressAnalyticsData> Function(ProgressPeriod)
    analyticsBuilder,
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1,
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          progressAnalyticsDataProvider.overrideWith((Ref ref) {
            return analyticsBuilder(ref.watch(progressPeriodProvider));
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: Builder(
            builder: (BuildContext context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: const ProgressPage(),
            ),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  AsyncValue<ProgressAnalyticsData> dataFor(
    ProgressPeriod period, {
    bool noCompletions = false,
    bool noGoals = false,
    bool noRecentActivity = false,
    int? pendingTaskCount,
  }) {
    final ProgressDateRange range = ProgressDateRange.forPeriod(
      period: period,
      now: now,
    );
    final DateTime yesterday = DateTime(now.year, now.month, now.day - 1, 11);
    final List<TaskHistoryEvent> completionEvents = noCompletions
        ? const <TaskHistoryEvent>[]
        : <TaskHistoryEvent>[
            TaskHistoryEvent(
              id: 'completion-a1',
              taskId: 'task-a',
              eventType: TaskHistoryEventType.completed,
              occurredAt: now,
            ),
            TaskHistoryEvent(
              id: 'completion-a2',
              taskId: 'task-a',
              eventType: TaskHistoryEventType.completed,
              occurredAt: yesterday,
            ),
            TaskHistoryEvent(
              id: 'completion-b',
              taskId: 'task-b',
              eventType: TaskHistoryEventType.completed,
              occurredAt: yesterday,
            ),
          ];
    final List<ProgressGoalSummary> goals = noGoals
        ? const <ProgressGoalSummary>[]
        : <ProgressGoalSummary>[
            ProgressGoalSummary(
              goal: Goal(
                id: 'goal-a',
                title: 'Finish the release',
                status: GoalStatus.active,
                createdAt: now,
                updatedAt: now,
              ),
              progress: const GoalProgress(pendingTasks: 1, completedTasks: 2),
            ),
          ];
    final List<TaskHistoryEntry> recentActivity = noRecentActivity
        ? const <TaskHistoryEntry>[]
        : <TaskHistoryEntry>[
            TaskHistoryEntry(
              event: TaskHistoryEvent(
                id: 'reopened',
                taskId: 'task-a',
                eventType: TaskHistoryEventType.reopened,
                occurredAt: now,
              ),
              taskTitle: 'Plan the build',
            ),
            TaskHistoryEntry(
              event: TaskHistoryEvent(
                id: 'completed',
                taskId: 'task-b',
                eventType: TaskHistoryEventType.completed,
                occurredAt: yesterday,
              ),
              taskTitle: 'Ship feature',
            ),
            TaskHistoryEntry(
              event: TaskHistoryEvent(
                id: 'created',
                taskId: 'task-c',
                eventType: TaskHistoryEventType.created,
                occurredAt: yesterday.subtract(const Duration(hours: 1)),
              ),
              taskTitle: 'Write test',
            ),
          ];

    return AsyncData<ProgressAnalyticsData>(
      ProgressAnalyticsData.fromEvents(
        dateRange: range,
        completionEvents: completionEvents,
        pendingTaskCount:
            pendingTaskCount ?? (period.dayCount == 7 ? 4 : period.dayCount),
        currentStreak: 3,
        recentActivity: recentActivity,
        activeGoals: goals,
      ),
    );
  }

  testWidgets(
    'renders overview, chart, consistency, goals and recent activity',
    (tester) async {
      await pumpProgress(
        tester,
        analyticsBuilder: (ProgressPeriod period) => dataFor(period),
      );

      expect(find.text('Your overview'), findsOneWidget);
      expect(find.text('Progress'), findsNothing);
      expect(find.text('Your productivity at a glance.'), findsOneWidget);
      expect(find.text('Tasks completed'), findsOneWidget);
      expect(find.text('Pending tasks'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>('progress-stat-value-Tasks completed'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('progress-stat-value-Pending tasks')),
        findsOneWidget,
      );
      expect(find.text('Daily activity'), findsOneWidget);
      expect(find.text('Consistency'), findsOneWidget);
      expect(find.text('Current streak'), findsOneWidget);
      expect(find.text('Active days'), findsOneWidget);
      expect(find.text('Goals'), findsOneWidget);
      expect(find.text('Overall task progress'), findsOneWidget);
      expect(find.text('Finish the release'), findsOneWidget);
      expect(find.text('Recent activity'), findsOneWidget);
      expect(find.text('Completed Ship feature'), findsOneWidget);
      expect(find.text('Reopened Plan the build'), findsOneWidget);
      expect(find.text('Created Write test'), findsOneWidget);
    },
  );

  testWidgets('renders composed analytics from the Phase 1 providers', (
    tester,
  ) async {
    final DateTime today = DateTime.now();
    final Goal goal = Goal(
      id: 'live-goal',
      title: 'Live goal',
      status: GoalStatus.active,
      createdAt: today,
      updatedAt: today,
    );
    final Task completed = Task(
      id: 'live-completed',
      title: 'Live completion',
      status: TaskStatus.completed,
      priority: TaskPriority.medium,
      goalId: goal.id,
      createdAt: today,
      updatedAt: today,
      completedAt: today,
    );
    final Task pending = Task(
      id: 'live-pending',
      title: 'Live pending task',
      status: TaskStatus.pending,
      priority: TaskPriority.medium,
      goalId: goal.id,
      createdAt: today,
      updatedAt: today,
    );
    final TaskHistoryEvent completionEvent = TaskHistoryEvent(
      id: 'live-completion-event',
      taskId: completed.id,
      eventType: TaskHistoryEventType.completed,
      occurredAt: today,
    );
    final _TestProgressAnalyticsRepository repository =
        _TestProgressAnalyticsRepository(
          completions: <TaskHistoryEvent>[completionEvent],
          pendingTaskCount: 1,
          currentStreak: 1,
          recentActivity: <TaskHistoryEntry>[
            TaskHistoryEntry(
              event: completionEvent,
              taskTitle: completed.title,
            ),
          ],
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressAnalyticsRepositoryProvider.overrideWithValue(repository),
          progressLocalDateProvider.overrideWith(
            () => _FixedProgressLocalDateController(today),
          ),
          goalListProvider.overrideWith(
            (Ref ref) => Stream.value(<Goal>[goal]),
          ),
          taskListProvider.overrideWith(
            (Ref ref) => Stream.value(<Task>[completed, pending]),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const ProgressPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('progress-stat-value-Tasks completed')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('progress-stat-value-Pending tasks')),
      findsOneWidget,
    );
    expect(find.text('Live goal'), findsOneWidget);
    expect(find.text('1 of 2 eligible tasks completed'), findsNWidgets(2));
    expect(find.text('Completed Live completion'), findsOneWidget);
  });

  testWidgets('switches among the three date ranges', (tester) async {
    final List<ProgressPeriod> requestedPeriods = <ProgressPeriod>[];
    await pumpProgress(
      tester,
      analyticsBuilder: (ProgressPeriod period) {
        requestedPeriods.add(period);
        return dataFor(period);
      },
    );

    for (final ProgressPeriod period in <ProgressPeriod>[
      ProgressPeriod.thirtyDays,
      ProgressPeriod.ninetyDays,
      ProgressPeriod.sevenDays,
    ]) {
      final Key key = ValueKey<String>('progress-period-${period.dayCount}');
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(find.byKey(key)).selected, isTrue);
      expect(requestedPeriods.last, period);
    }
  });

  testWidgets('empty chart retains pending and goal information', (
    tester,
  ) async {
    await pumpProgress(
      tester,
      analyticsBuilder: (ProgressPeriod period) =>
          dataFor(period, noCompletions: true, noRecentActivity: true),
    );

    expect(
      find.text('No task completions in this period yet.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('progress-stat-value-Pending tasks')),
      findsOneWidget,
    );
    expect(find.text('Finish the release'), findsOneWidget);
    expect(find.text('No recent task activity'), findsOneWidget);
  });

  testWidgets('goal cards show task counts, bars and supported percentages', (
    tester,
  ) async {
    await pumpProgress(
      tester,
      analyticsBuilder: (ProgressPeriod period) => dataFor(period),
    );

    await tester.ensureVisible(find.text('Finish the release'));
    expect(find.text('2 of 3 eligible tasks completed'), findsNWidgets(2));
    expect(find.text('67%'), findsNWidgets(2));
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
  });

  testWidgets(
    'no active goals and no eligible tasks do not invent percentages',
    (tester) async {
      await pumpProgress(
        tester,
        analyticsBuilder: (ProgressPeriod period) =>
            dataFor(period, noGoals: true),
      );
      expect(find.text('No active goals'), findsOneWidget);

      await pumpProgress(
        tester,
        analyticsBuilder: (ProgressPeriod period) {
          final AsyncValue<ProgressAnalyticsData> data = dataFor(period);
          final ProgressAnalyticsData source = data.requireValue;
          return AsyncData<ProgressAnalyticsData>(
            ProgressAnalyticsData.fromEvents(
              dateRange: source.dateRange,
              completionEvents: const [],
              pendingTaskCount: source.pendingTaskCount,
              currentStreak: source.currentStreak,
              recentActivity: const [],
              activeGoals: <ProgressGoalSummary>[
                ProgressGoalSummary(
                  goal: source.activeGoals.single.goal,
                  progress: const GoalProgress(
                    pendingTasks: 0,
                    completedTasks: 0,
                  ),
                ),
              ],
            ),
          );
        },
      );

      expect(find.text('No eligible tasks yet'), findsNWidgets(2));
      expect(find.text('0%'), findsNothing);
    },
  );

  testWidgets('loading and error states retain the range selector and retry', (
    tester,
  ) async {
    await pumpProgress(
      tester,
      settle: false,
      analyticsBuilder: (_) => const AsyncLoading<ProgressAnalyticsData>(),
    );
    expect(find.text('Loading progress analytics'), findsOneWidget);
    expect(find.text('7 days'), findsOneWidget);

    int attempts = 0;
    await pumpProgress(
      tester,
      analyticsBuilder: (ProgressPeriod period) {
        attempts++;
        return attempts == 1
            ? AsyncError<ProgressAnalyticsData>(
                StateError('private database detail'),
                StackTrace.current,
              )
            : dataFor(period);
      },
    );
    expect(
      find.text('Could not load progress. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private database detail'), findsNothing);

    await tester.tap(find.text('Retry progress'));
    await tester.pumpAndSettle();
    expect(attempts, greaterThan(1));
    expect(find.text('Tasks completed'), findsOneWidget);
  });

  testWidgets('respects light and dark theme colors', (tester) async {
    for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      await pumpProgress(
        tester,
        themeMode: mode,
        analyticsBuilder: (ProgressPeriod period) => dataFor(period),
      );
      final BuildContext context = tester.element(
        find.byKey(const ValueKey<String>('progress-activity-chart')),
      );
      expect(
        Theme.of(context).brightness,
        mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
      );
    }
  });

  testWidgets('fits a narrow screen with enlarged text', (tester) async {
    tester.view.physicalSize = const Size(320, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpProgress(
      tester,
      textScale: 1.8,
      analyticsBuilder: (ProgressPeriod period) => dataFor(period),
    );

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey<String>('progress-activity-chart')),
      findsOneWidget,
    );
    expect(find.text('Your overview'), findsOneWidget);
  });
}

class _FixedProgressLocalDateController extends ProgressLocalDateController {
  _FixedProgressLocalDateController(this.date);

  final DateTime date;

  @override
  DateTime build() => DateTime(date.year, date.month, date.day);
}

class _TestProgressAnalyticsRepository implements ProgressAnalyticsRepository {
  const _TestProgressAnalyticsRepository({
    required this.completions,
    required this.pendingTaskCount,
    required this.currentStreak,
    required this.recentActivity,
  });

  final List<TaskHistoryEvent> completions;
  final int pendingTaskCount;
  final int currentStreak;
  final List<TaskHistoryEntry> recentActivity;

  @override
  Stream<List<TaskHistoryEvent>> watchCompletions(ProgressDateRange range) =>
      Stream<List<TaskHistoryEvent>>.value(completions);

  @override
  Stream<int> watchCurrentStreak({required DateTime now}) =>
      Stream<int>.value(currentStreak);

  @override
  Stream<int> watchPendingTaskCount() => Stream<int>.value(pendingTaskCount);

  @override
  Stream<List<TaskHistoryEntry>> watchRecentActivity({required int limit}) =>
      Stream<List<TaskHistoryEntry>>.value(recentActivity.take(limit).toList());
}
