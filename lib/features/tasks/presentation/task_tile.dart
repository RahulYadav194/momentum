import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../domain/task.dart';
import 'task_metadata.dart';

/// A single task rendered as a Material 3 list tile.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onReopen,
    required this.onTap,
    required this.onDelete,
    this.showGoalContext = true,
  });

  final Task task;
  final ValueChanged<bool> onToggle;
  final VoidCallback onReopen;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool showGoalContext;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Semantics(
      key: ValueKey<String>('task-actions-${task.id}'),
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        CustomSemanticsAction(
          label: '${task.isCompleted ? 'Archive' : 'Delete'} ${task.title}',
        ): onDelete,
      },
      child: Dismissible(
        key: ValueKey<String>(task.id),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) async {
          onDelete();
          return false;
        },
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          color: task.isCompleted
              ? colors.primaryContainer
              : colors.errorContainer,
          child: Icon(
            task.isCompleted ? Icons.archive_outlined : Icons.delete_outline,
            color: task.isCompleted
                ? colors.onPrimaryContainer
                : colors.onErrorContainer,
          ),
        ),
        child: ListTile(
          onTap: task.areDetailsLocked ? null : onTap,
          leading: Checkbox(
            value: task.isCompleted,
            semanticLabel: task.isCompleted
                ? 'Completed ${task.title}'
                : 'Mark ${task.title} as complete',
            onChanged: task.isCompleted
                ? null
                : (bool? value) => onToggle(value ?? false),
          ),
          title: Text(
            task.title,
            style: task.isCompleted
                ? theme.textTheme.bodyLarge?.copyWith(
                    decoration: TextDecoration.lineThrough,
                    color: colors.onSurfaceVariant,
                  )
                : theme.textTheme.bodyLarge,
          ),
          subtitle: _buildSubtitle(context),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (task.areDetailsLocked)
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Tooltip(
                    message: 'Task details locked after completion',
                    child: Icon(Icons.lock_outline, size: 18),
                  ),
                ),
              if (task.isCompleted)
                IconButton(
                  onPressed: onReopen,
                  tooltip: 'Reopen ${task.title}',
                  icon: const Icon(Icons.undo),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _buildSubtitle(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (task.description != null && task.description!.isNotEmpty)
          Text(task.description!),
        TaskMetadata(task: task, showGoalContext: showGoalContext),
      ],
    );
  }
}
