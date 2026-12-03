import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/async_state.dart';
import '../../shared/widgets/empty_state.dart';
import '../tasks/data/task_providers.dart';
import '../tasks/domain/task.dart';
import '../tasks/domain/task_history_entry.dart';
import '../tasks/presentation/task_form_sheet.dart';
import 'data/goal_providers.dart';
import 'domain/goal.dart';
import 'domain/goal_activity.dart';
import 'domain/goal_history_event.dart';
import 'domain/goal_progress.dart';
import 'domain/goal_repository.dart';
import 'presentation/goal_form_sheet.dart';
import 'presentation/goal_target_date_label.dart';
import 'presentation/goal_task_workspace.dart';

/// Shows a Goal and the tasks currently associated with it.
class GoalDetailsPage extends ConsumerWidget {
  const GoalDetailsPage({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<Goal?> goalAsync = ref.watch(goalByIdProvider(goalId));
    final AsyncValue<List<Task>> tasksAsync = ref.watch(
      tasksForGoalProvider(goalId),
    );
    final AsyncValue<List<GoalHistoryEvent>> goalHistoryAsync = ref.watch(
      goalHistoryProvider(goalId),
    );
    final AsyncValue<List<TaskHistoryEntry>> taskHistoryAsync = ref.watch(
      taskHistoryEntriesProvider,
    );
    final String title = goalAsync.asData?.value?.title ?? 'Goal details';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: goalAsync.when(
        loading: () =>
            const Center(child: AsyncLoadingState(message: 'Loading Goal')),
        error: (Object error, StackTrace stackTrace) => Center(
          child: AsyncErrorState(
            message: 'Could not load this Goal. Please try again.',
            retryLabel: 'Retry Goal',
            onRetry: () => ref.invalidate(goalByIdProvider(goalId)),
          ),
        ),
        data: (Goal? goal) {
          if (goal == null) {
            return const EmptyState(
              icon: Icons.flag_outlined,
              title: 'Goal not found',
              message: 'This Goal may have been removed from the database.',
            );
          }
          return _GoalDetailsContent(
            goal: goal,
            tasksAsync: tasksAsync,
            goalHistoryAsync: goalHistoryAsync,
            taskHistoryAsync: taskHistoryAsync,
            onCreateTask: () => _createTask(context, ref, goal),
            onEdit: () => _editGoal(context, ref, goal),
            onComplete: () => _confirmLifecycleAction(
              context,
              ref,
              goal,
              action: _GoalLifecycleAction.complete,
            ),
            onReopen: () => _confirmLifecycleAction(
              context,
              ref,
              goal,
              action: _GoalLifecycleAction.reopen,
            ),
            onArchive: () => _confirmLifecycleAction(
              context,
              ref,
              goal,
              action: _GoalLifecycleAction.archive,
            ),
            onRestore: () => _confirmLifecycleAction(
              context,
              ref,
              goal,
              action: _GoalLifecycleAction.restore,
            ),
            onRetryTasks: () => ref.invalidate(tasksForGoalProvider(goalId)),
            onRetryActivity: () {
              ref.invalidate(goalHistoryProvider(goalId));
              ref.invalidate(taskHistoryEntriesProvider);
            },
          );
        },
      ),
    );
  }

  Future<void> _createTask(
    BuildContext context,
    WidgetRef ref,
    Goal goal,
  ) async {
    if (!goal.isActive) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => TaskFormSheet(
        initialGoalId: goal.id,
        onSave:
            ({
              required String title,
              String? description,
              required TaskPriority priority,
              DateTime? dueDate,
              DateTime? plannedDate,
              String? goalId,
            }) async {
              await ref
                  .read(taskRepositoryProvider)
                  .create(
                    TaskDraft(
                      title: title,
                      description: description,
                      priority: priority,
                      dueDate: dueDate,
                      plannedDate: plannedDate,
                      goalId: goalId,
                    ),
                  );
            },
      ),
    );
  }

  Future<void> _editGoal(BuildContext context, WidgetRef ref, Goal goal) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => GoalFormSheet(
        initialGoal: goal,
        onSave:
            ({
              required String title,
              String? description,
              DateTime? targetDate,
            }) async {
              final GoalRepository repository = ref.read(
                goalRepositoryProvider,
              );
              await repository.update(
                goal.id,
                GoalUpdate(
                  title: title,
                  description: description,
                  clearDescription: description == null,
                  targetDate: targetDate,
                  clearTargetDate:
                      targetDate == null && goal.targetDate != null,
                ),
              );
            },
      ),
    );
  }

  Future<void> _confirmLifecycleAction(
    BuildContext context,
    WidgetRef ref,
    Goal goal, {
    required _GoalLifecycleAction action,
  }) async {
    final List<Task>? loadedTasks = ref
        .read(tasksForGoalProvider(goal.id))
        .asData
        ?.value;
    final int pendingCount =
        loadedTasks
            ?.where(
              (Task task) =>
                  task.goalId == goal.id &&
                  task.status == TaskStatus.pending &&
                  task.archivedAt == null &&
                  task.deletedAt == null,
            )
            .length ??
        0;
    final String title;
    final String message;
    final String confirmLabel;
    switch (action) {
      case _GoalLifecycleAction.complete:
        title = 'Complete Goal?';
        confirmLabel = 'Complete';
        message = pendingCount > 0
            ? '$pendingCount pending ${pendingCount == 1 ? 'task will' : 'tasks will'} remain pending. Completing this Goal will not change its associated tasks.'
            : 'Completing this Goal will not change its associated tasks. Pending tasks, if any, will remain pending.';
      case _GoalLifecycleAction.reopen:
        title = 'Reopen Goal?';
        confirmLabel = 'Reopen';
        message =
            'This Goal will return to Active. Its associated tasks will not be changed.';
      case _GoalLifecycleAction.archive:
        title = 'Archive Goal?';
        confirmLabel = 'Archive';
        message =
            'This Goal will move to Archived and remain available with its associated tasks. The tasks will not be changed.';
      case _GoalLifecycleAction.restore:
        title = 'Restore Goal?';
        confirmLabel = 'Restore';
        message =
            'This Goal will return to the Active or Completed list according to its current status. Its associated tasks will not be changed.';
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final GoalRepository repository = ref.read(goalRepositoryProvider);
      switch (action) {
        case _GoalLifecycleAction.complete:
          await repository.complete(goal.id);
        case _GoalLifecycleAction.reopen:
          await repository.reopen(goal.id);
        case _GoalLifecycleAction.archive:
          await repository.archive(goal.id);
        case _GoalLifecycleAction.restore:
          await repository.restore(goal.id);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${goal.title} ${action.successMessage}')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not ${action.verb} Goal: $error')),
      );
    }
  }
}

enum _GoalLifecycleAction { complete, reopen, archive, restore }

extension on _GoalLifecycleAction {
  String get verb => switch (this) {
    _GoalLifecycleAction.complete => 'complete',
    _GoalLifecycleAction.reopen => 'reopen',
    _GoalLifecycleAction.archive => 'archive',
    _GoalLifecycleAction.restore => 'restore',
  };

  String get successMessage => switch (this) {
    _GoalLifecycleAction.complete => 'completed',
    _GoalLifecycleAction.reopen => 'reopened',
    _GoalLifecycleAction.archive => 'archived',
    _GoalLifecycleAction.restore => 'restored',
  };
}

class _GoalDetailsContent extends StatelessWidget {
  const _GoalDetailsContent({
    required this.goal,
    required this.tasksAsync,
    required this.goalHistoryAsync,
    required this.taskHistoryAsync,
    required this.onCreateTask,
    required this.onEdit,
    required this.onComplete,
    required this.onReopen,
    required this.onArchive,
    required this.onRestore,
    required this.onRetryTasks,
    required this.onRetryActivity,
  });

  final Goal goal;
  final AsyncValue<List<Task>> tasksAsync;
  final AsyncValue<List<GoalHistoryEvent>> goalHistoryAsync;
  final AsyncValue<List<TaskHistoryEntry>> taskHistoryAsync;
  final VoidCallback onCreateTask;
  final VoidCallback onEdit;
  final VoidCallback onComplete;
  final VoidCallback onReopen;
  final VoidCallback onArchive;
  final VoidCallback onRestore;
  final VoidCallback onRetryTasks;
  final VoidCallback onRetryActivity;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Chip(
                      avatar: Icon(
                        goal.isArchived
                            ? Icons.inventory_2_outlined
                            : goal.isCompleted
                            ? Icons.check_circle_outline
                            : Icons.flag_outlined,
                        size: 18,
                      ),
                      label: Text(
                        goal.isArchived
                            ? 'Archived'
                            : goal.isCompleted
                            ? 'Completed'
                            : 'Active',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(goal.title, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      goal.description ?? 'No description',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    if (goal.targetDate == null)
                      const Text('No target date')
                    else
                      GoalTargetDateLabel(targetDate: goal.targetDate!),
                    if (goal.isArchived) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        'Archived Goals and their associated tasks are shown read-only.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (goal.isActive)
                  FilledButton.icon(
                    onPressed: onCreateTask,
                    icon: const Icon(Icons.add_task),
                    label: const Text('Create task'),
                  ),
                if (!goal.isArchived)
                  OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                if (goal.isArchived)
                  FilledButton.icon(
                    onPressed: onRestore,
                    icon: const Icon(Icons.unarchive_outlined),
                    label: const Text('Restore'),
                  )
                else ...<Widget>[
                  if (goal.isCompleted)
                    FilledButton.icon(
                      onPressed: onReopen,
                      icon: const Icon(Icons.undo),
                      label: const Text('Reopen'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: onComplete,
                      icon: const Icon(Icons.check),
                      label: const Text('Complete Goal'),
                    ),
                  OutlinedButton.icon(
                    onPressed: onArchive,
                    icon: const Icon(Icons.archive_outlined),
                    label: const Text('Archive'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Text('Associated tasks', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            tasksAsync.when(
              loading: () =>
                  const AsyncLoadingState(message: 'Loading Goal tasks'),
              error: (Object error, StackTrace stackTrace) => AsyncErrorState(
                message: 'Could not load Goal tasks. Please try again.',
                retryLabel: 'Retry Goal tasks',
                onRetry: onRetryTasks,
              ),
              data: (List<Task> tasks) => _buildTaskContent(context, tasks),
            ),
            const SizedBox(height: 20),
            Text('Recent activity', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Events sharing a recorded time are shown in a stable order; '
              'their actual sequence is unavailable.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            _buildActivityContent(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskContent(BuildContext context, List<Task> tasks) {
    final Map<String, Task> uniqueTasks = <String, Task>{
      for (final Task task in tasks)
        if (task.goalId == goal.id) task.id: task,
    };
    final List<Task> associatedTasks = uniqueTasks.values.toList();
    final GoalProgress progress = GoalProgress.fromTasks(
      goalId: goal.id,
      tasks: associatedTasks,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  goal.isArchived ? 'Current task counts' : 'Task progress',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '${progress.completedTasks} of ${progress.totalTasks} eligible tasks completed',
                ),
                Wrap(
                  spacing: 24,
                  runSpacing: 8,
                  children: <Widget>[
                    _TaskCount(
                      label: 'Pending tasks',
                      count: progress.pendingTasks,
                    ),
                    _TaskCount(
                      label: 'Completed tasks',
                      count: progress.completedTasks,
                    ),
                  ],
                ),
                if (progress.isEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  const Text('No eligible tasks yet.'),
                ],
                if (goal.isArchived) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'Progress is not shown for archived Goals.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ] else if (!progress.isEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: progress.completionRatio),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text('Eligible tasks', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        GoalTaskWorkspace(
          goalId: goal.id,
          tasks: associatedTasks,
          isArchivedGoal: goal.isArchived,
        ),
      ],
    );
  }

  Widget _buildActivityContent(BuildContext context) {
    return tasksAsync.when(
      loading: () => const AsyncLoadingState(message: 'Loading Goal activity'),
      error: (Object error, StackTrace stackTrace) => AsyncErrorState(
        message: 'Could not load Goal activity. Please try again.',
        retryLabel: 'Retry activity',
        onRetry: onRetryTasks,
      ),
      data: (List<Task> tasks) => goalHistoryAsync.when(
        loading: () =>
            const AsyncLoadingState(message: 'Loading Goal activity'),
        error: (Object error, StackTrace stackTrace) => AsyncErrorState(
          message: 'Could not load Goal activity. Please try again.',
          retryLabel: 'Retry activity',
          onRetry: onRetryActivity,
        ),
        data: (List<GoalHistoryEvent> goalEvents) => taskHistoryAsync.when(
          loading: () =>
              const AsyncLoadingState(message: 'Loading Goal activity'),
          error: (Object error, StackTrace stackTrace) => AsyncErrorState(
            message: 'Could not load Goal activity. Please try again.',
            retryLabel: 'Retry activity',
            onRetry: onRetryActivity,
          ),
          data: (List<TaskHistoryEntry> taskEntries) {
            final List<GoalActivityItem> activity = buildGoalActivity(
              goalId: goal.id,
              associatedTaskIds: tasks.map((Task task) => task.id),
              goalEvents: goalEvents,
              taskEntries: taskEntries,
            );
            if (activity.isEmpty) {
              return const EmptyState(
                icon: Icons.history,
                title: 'No recent activity',
                message: 'Goal lifecycle and task activity will appear here.',
              );
            }
            return Card(
              child: Column(
                children: activity.map((GoalActivityItem item) {
                  final String label = item.taskTitle == null
                      ? item.label
                      : '${item.taskTitle} - ${item.label}';
                  return ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(label),
                    subtitle: Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatMediumDate(item.occurredAt),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TaskCount extends StatelessWidget {
  const _TaskCount({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count $label',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('$count', style: Theme.of(context).textTheme.titleLarge),
            Text(label),
          ],
        ),
      ),
    );
  }
}
