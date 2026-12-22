import 'package:flutter/material.dart';
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/goals/domain/goal_progress.dart';
import 'package:momentum/features/progress/domain/progress_analytics.dart';
import 'package:momentum/features/tasks/domain/task_history_entry.dart';

class ProgressOverviewSection extends StatelessWidget {
  const ProgressOverviewSection({super.key, required this.data});

  final ProgressAnalyticsData data;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: _StatisticCard(
            icon: Icons.check_circle_outline,
            label: 'Tasks completed',
            value: '${data.uniqueCompletedTaskCount}',
            semanticsLabel:
                '${data.uniqueCompletedTaskCount} unique tasks completed '
                'in the selected period',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatisticCard(
            icon: Icons.pending_actions_outlined,
            label: 'Pending tasks',
            value: '${data.pendingTaskCount}',
            semanticsLabel: '${data.pendingTaskCount} pending tasks',
          ),
        ),
      ],
    );
  }
}

class ProgressConsistencySection extends StatelessWidget {
  const ProgressConsistencySection({super.key, required this.data});

  final ProgressAnalyticsData data;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _SectionHeading(title: 'Consistency'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _ConsistencyValue(
                    icon: Icons.local_fire_department_outlined,
                    value: '${data.currentStreak}',
                    label: 'Current streak',
                  ),
                ),
                Container(
                  width: 1,
                  height: 48,
                  color: theme.colorScheme.outlineVariant,
                ),
                Expanded(
                  child: _ConsistencyValue(
                    icon: Icons.calendar_month_outlined,
                    value: '${data.activeDayCount}',
                    label: 'Active days',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ProgressGoalsSection extends StatelessWidget {
  const ProgressGoalsSection({super.key, required this.data});

  final ProgressAnalyticsData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _SectionHeading(title: 'Goals'),
        if (data.activeGoals.isEmpty)
          const _SectionEmptyCard(
            key: ValueKey<String>('progress-goals-empty'),
            icon: Icons.flag_outlined,
            title: 'No active goals',
            message: 'Create a goal to connect tasks with a longer-term aim.',
          )
        else ...<Widget>[
          _OverallGoalProgress(progress: data.overallGoalProgress),
          const SizedBox(height: 8),
          for (final ProgressGoalSummary summary in data.activeGoals)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _GoalProgressCard(summary: summary),
            ),
        ],
      ],
    );
  }
}

class ProgressRecentActivitySection extends StatelessWidget {
  const ProgressRecentActivitySection({super.key, required this.entries});

  final List<TaskHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _SectionHeading(title: 'Recent activity'),
        if (entries.isEmpty)
          const _SectionEmptyCard(
            key: ValueKey<String>('progress-recent-activity-empty'),
            icon: Icons.history,
            title: 'No recent task activity',
            message:
                'Task creation, completion and reopening will appear here.',
          )
        else
          Card(
            child: Column(
              children: <Widget>[
                for (
                  int index = 0;
                  index < entries.length;
                  index++
                ) ...<Widget>[
                  if (index > 0) const Divider(height: 1, indent: 56),
                  _RecentActivityTile(entry: entries[index]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _StatisticCard extends StatelessWidget {
  const _StatisticCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.semanticsLabel,
  });

  final IconData icon;
  final String label;
  final String value;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(icon, color: theme.colorScheme.primary, size: 22),
                const SizedBox(height: 10),
                Text(
                  value,
                  key: ValueKey<String>('progress-stat-value-$label'),
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConsistencyValue extends StatelessWidget {
  const _ConsistencyValue({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      label: '$value days $label',
      child: ExcludeSemantics(
        child: Column(
          children: <Widget>[
            Icon(icon, color: theme.colorScheme.primary, size: 22),
            const SizedBox(height: 4),
            Text(value, style: theme.textTheme.titleLarge),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverallGoalProgress extends StatelessWidget {
  const _OverallGoalProgress({required this.progress});

  final GoalProgress progress;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _GoalProgressContent(
          title: 'Overall task progress',
          completedTasks: progress.completedTasks,
          totalTasks: progress.totalTasks,
          completionRatio: progress.completionRatio,
        ),
      ),
    );
  }
}

class _GoalProgressCard extends StatelessWidget {
  const _GoalProgressCard({required this.summary});

  final ProgressGoalSummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _GoalProgressContent(
          title: summary.goal.title,
          completedTasks: summary.progress.completedTasks,
          totalTasks: summary.progress.totalTasks,
          completionRatio: summary.progress.completionRatio,
        ),
      ),
    );
  }
}

class _GoalProgressContent extends StatelessWidget {
  const _GoalProgressContent({
    required this.title,
    required this.completedTasks,
    required this.totalTasks,
    required this.completionRatio,
  });

  final String title;
  final int completedTasks;
  final int totalTasks;
  final double? completionRatio;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int? percentage = completionRatio == null
        ? null
        : (completionRatio! * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        if (completionRatio == null)
          Text(
            'No eligible tasks yet',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else ...<Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: <Widget>[
              Text('$completedTasks of $totalTasks eligible tasks completed'),
              Text(
                '$percentage%',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            label: '$percentage percent of eligible tasks completed',
            child: ExcludeSemantics(
              child: LinearProgressIndicator(value: completionRatio),
            ),
          ),
        ],
      ],
    );
  }
}

class _RecentActivityTile extends StatelessWidget {
  const _RecentActivityTile({required this.entry});

  final TaskHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String action = switch (entry.event.eventType) {
      TaskHistoryEventType.created => 'Created',
      TaskHistoryEventType.completed => 'Completed',
      TaskHistoryEventType.reopened => 'Reopened',
      _ => 'Updated',
    };
    final IconData icon = switch (entry.event.eventType) {
      TaskHistoryEventType.created => Icons.add_task,
      TaskHistoryEventType.completed => Icons.check_circle_outline,
      TaskHistoryEventType.reopened => Icons.undo_outlined,
      _ => Icons.history,
    };
    final String taskTitle = entry.taskTitle ?? 'Task';
    final DateTime occurredAt = entry.event.occurredAt.toLocal();
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      context,
    );
    final String timestamp =
        '${localizations.formatMediumDate(occurredAt)} · '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(occurredAt))}';

    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(
        '$action $taskTitle',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(timestamp),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );
}

class _SectionEmptyCard extends StatelessWidget {
  const _SectionEmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
