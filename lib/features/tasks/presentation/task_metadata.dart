import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../goals/data/goal_providers.dart';
import '../../goals/domain/goal.dart';
import '../domain/task.dart';

/// Displays a task's independent plan/deadline dates and priority.
class TaskMetadata extends ConsumerWidget {
  const TaskMetadata({
    super.key,
    required this.task,
    this.showGoalContext = true,
  });

  final Task task;
  final bool showGoalContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      context,
    );
    final ThemeData theme = Theme.of(context);
    final List<Widget> metadata = <Widget>[];

    if (task.plannedDate != null) {
      metadata.add(
        Text(
          'Planned ${localizations.formatMediumDate(task.plannedDate!)}',
          style: theme.textTheme.bodySmall,
        ),
      );
    }
    if (task.dueDate != null) {
      metadata.add(
        Text(
          'Due ${localizations.formatMediumDate(task.dueDate!)}',
          style: theme.textTheme.bodySmall,
        ),
      );
    }
    if (showGoalContext && task.goalId != null) {
      final AsyncValue<List<Goal>> goalsAsync = ref.watch(goalListProvider);
      Goal? goal;
      for (final Goal candidate in goalsAsync.asData?.value ?? const <Goal>[]) {
        if (candidate.id == task.goalId) {
          goal = candidate;
          break;
        }
      }
      final String goalLabel = goal == null
          ? 'Goal: unavailable'
          : 'Goal: ${goal.title}${goal.isArchived
                ? ' (Archived)'
                : goal.isCompleted
                ? ' (Completed)'
                : ''}';
      metadata.add(Text(goalLabel, style: theme.textTheme.bodySmall));
    }

    final (
      String label,
      Color background,
      Color foreground,
    ) = switch (task.priority) {
      TaskPriority.low => (
        'Low',
        theme.colorScheme.tertiaryContainer,
        theme.colorScheme.onTertiaryContainer,
      ),
      TaskPriority.medium => (
        'Medium',
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
      ),
      TaskPriority.high => (
        'High',
        theme.colorScheme.errorContainer,
        theme.colorScheme.onErrorContainer,
      ),
    };

    metadata.add(
      Semantics(
        key: ValueKey<String>('task-priority-${task.id}'),
        label: '$label priority',
        child: ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: foreground),
            ),
          ),
        ),
      ),
    );

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: metadata,
    );
  }
}
