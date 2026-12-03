import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/empty_state.dart';
import '../../tasks/data/task_providers.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/presentation/task_archiving.dart';
import '../../tasks/presentation/task_deletion.dart';
import '../../tasks/presentation/task_form_sheet.dart';
import '../../tasks/presentation/task_tile.dart';
import '../domain/goal_task_planning.dart';

class GoalTaskWorkspace extends ConsumerStatefulWidget {
  const GoalTaskWorkspace({
    super.key,
    required this.goalId,
    required this.tasks,
    required this.isArchivedGoal,
  });

  final String goalId;
  final List<Task> tasks;
  final bool isArchivedGoal;

  @override
  ConsumerState<GoalTaskWorkspace> createState() => _GoalTaskWorkspaceState();
}

enum _TaskStatusFilter { all, pending, completed }

class _GoalTaskWorkspaceState extends ConsumerState<GoalTaskWorkspace>
    with WidgetsBindingObserver {
  Timer? _dateRefreshTimer;
  _TaskStatusFilter _statusFilter = _TaskStatusFilter.all;
  GoalTaskPlanningCategory? _planningFilter;
  GoalTaskSort _sort = GoalTaskSort.newestCreatedFirst;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDateRefresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDate();
    } else if (state == AppLifecycleState.paused) {
      _dateRefreshTimer?.cancel();
      _dateRefreshTimer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dateRefreshTimer?.cancel();
    super.dispose();
  }

  void _scheduleDateRefresh() {
    _dateRefreshTimer?.cancel();
    final DateTime now = DateTime.now();
    final DateTime nextDay = DateTime(now.year, now.month, now.day + 1);
    final Duration untilNextDay = nextDay.difference(now);
    _dateRefreshTimer = Timer(
      untilNextDay <= Duration.zero ? const Duration(seconds: 1) : untilNextDay,
      _refreshDate,
    );
  }

  void _refreshDate() {
    if (!mounted) return;
    _dateRefreshTimer?.cancel();
    setState(() {});
    _scheduleDateRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final GoalTaskPlanningSections sections = classifyGoalTasks(
      goalId: widget.goalId,
      tasks: widget.tasks,
      referenceDate: DateTime.now(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildControls(context, sections),
        const SizedBox(height: 12),
        _buildTaskSections(context, sections),
        if (sections.retained.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            'Retained tasks (not included in progress)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          ...sections.retained.map(
            (Task task) =>
                GoalTaskReadOnlyTile(task: task, showRetentionStatus: true),
          ),
        ],
      ],
    );
  }

  Widget _buildControls(
    BuildContext context,
    GoalTaskPlanningSections sections,
  ) {
    final List<(GoalTaskPlanningCategory, String, int)> categories =
        <(GoalTaskPlanningCategory, String, int)>[
          (
            GoalTaskPlanningCategory.unplanned,
            'Unplanned',
            sections.unplanned.length,
          ),
          (GoalTaskPlanningCategory.today, 'Today', sections.today.length),
          (
            GoalTaskPlanningCategory.upcoming,
            'Upcoming',
            sections.upcoming.length,
          ),
          (
            GoalTaskPlanningCategory.overduePlan,
            'Overdue plan',
            sections.overduePlan.length,
          ),
        ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Status', style: Theme.of(context).textTheme.labelSmall),
                SegmentedButton<_TaskStatusFilter>(
                  key: const ValueKey<String>('goal-task-status-filter'),
                  showSelectedIcon: false,
                  segments: const <ButtonSegment<_TaskStatusFilter>>[
                    ButtonSegment<_TaskStatusFilter>(
                      value: _TaskStatusFilter.all,
                      label: Text('All'),
                    ),
                    ButtonSegment<_TaskStatusFilter>(
                      value: _TaskStatusFilter.pending,
                      label: Text('Pending'),
                    ),
                    ButtonSegment<_TaskStatusFilter>(
                      value: _TaskStatusFilter.completed,
                      label: Text('Completed'),
                    ),
                  ],
                  selected: <_TaskStatusFilter>{_statusFilter},
                  onSelectionChanged: (Set<_TaskStatusFilter> selected) {
                    setState(() {
                      _statusFilter = selected.single;
                      if (_statusFilter != _TaskStatusFilter.pending) {
                        _planningFilter = null;
                      }
                    });
                  },
                ),
              ],
            ),
            DropdownButton<GoalTaskSort>(
              key: const ValueKey<String>('goal-task-sort'),
              value: _sort,
              onChanged: (GoalTaskSort? value) {
                if (value != null) setState(() => _sort = value);
              },
              items: const <DropdownMenuItem<GoalTaskSort>>[
                DropdownMenuItem<GoalTaskSort>(
                  value: GoalTaskSort.newestCreatedFirst,
                  child: Text('Newest created first'),
                ),
                DropdownMenuItem<GoalTaskSort>(
                  value: GoalTaskSort.planDateAscending,
                  child: Text('Plan Date ascending'),
                ),
                DropdownMenuItem<GoalTaskSort>(
                  value: GoalTaskSort.dueDateAscending,
                  child: Text('Due Date ascending'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Pending plan overview',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: <Widget>[
            FilterChip(
              key: const ValueKey<String>('goal-planning-filter-all'),
              label: const Text('All plans'),
              selected: _planningFilter == null,
              onSelected: (_) => setState(() => _planningFilter = null),
            ),
            ...categories.map((
              (GoalTaskPlanningCategory, String, int) category,
            ) {
              final (GoalTaskPlanningCategory value, String label, int count) =
                  category;
              return FilterChip(
                key: ValueKey<String>('goal-planning-filter-${value.name}'),
                label: Text('$label $count'),
                selected: _planningFilter == value,
                onSelected: (_) {
                  setState(() {
                    _planningFilter = _planningFilter == value ? null : value;
                    if (_planningFilter != null) {
                      _statusFilter = _TaskStatusFilter.pending;
                    }
                  });
                },
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildTaskSections(
    BuildContext context,
    GoalTaskPlanningSections sections,
  ) {
    final bool showPending = _statusFilter != _TaskStatusFilter.completed;
    final bool showCompleted = _statusFilter != _TaskStatusFilter.pending;
    final bool hasVisiblePending = _planningFilter == null
        ? sections.pendingCount > 0
        : sections.tasksFor(_planningFilter!).isNotEmpty;
    final bool hasVisibleCompleted =
        showCompleted && sections.completed.isNotEmpty;

    if (!hasVisiblePending && !hasVisibleCompleted) {
      if (_planningFilter != null) {
        return _emptyState(
          title: 'No ${_categoryLabel(_planningFilter!)} tasks',
          message: 'No pending tasks match this planning category.',
          clearCategory: true,
        );
      }
      if (_statusFilter == _TaskStatusFilter.completed) {
        return const EmptyState(
          icon: Icons.check_circle_outline,
          title: 'No completed tasks',
          message: 'Completed tasks for this Goal will appear here.',
        );
      }
      if (_statusFilter == _TaskStatusFilter.pending) {
        return const EmptyState(
          icon: Icons.checklist_outlined,
          title: 'No pending tasks',
          message: 'Pending tasks for this Goal will appear here.',
        );
      }
      return const EmptyState(
        icon: Icons.checklist_outlined,
        title: 'No eligible tasks',
        message: 'Active associated tasks will appear here.',
      );
    }

    final List<Widget> children = <Widget>[];
    if (showPending && hasVisiblePending) {
      final List<GoalTaskPlanningCategory> categories = _planningFilter == null
          ? <GoalTaskPlanningCategory>[
              GoalTaskPlanningCategory.unplanned,
              GoalTaskPlanningCategory.today,
              GoalTaskPlanningCategory.upcoming,
              GoalTaskPlanningCategory.overduePlan,
            ]
          : <GoalTaskPlanningCategory>[_planningFilter!];

      for (final GoalTaskPlanningCategory category in categories) {
        final List<Task> categoryTasks = sortGoalTasks(
          sections.tasksFor(category),
          _sort,
        );
        if (categoryTasks.isEmpty) continue;
        if (children.isNotEmpty) children.add(const SizedBox(height: 8));
        children.add(
          _buildTaskList(
            context,
            title: _categoryLabel(category),
            tasks: categoryTasks,
          ),
        );
      }
    } else if (showPending &&
        _statusFilter == _TaskStatusFilter.all &&
        sections.pendingCount == 0) {
      children.add(
        Text('No pending tasks', style: Theme.of(context).textTheme.bodySmall),
      );
    }

    if (hasVisibleCompleted) {
      if (children.isNotEmpty) children.add(const SizedBox(height: 12));
      children.add(
        _buildTaskList(
          context,
          title: 'Completed tasks',
          tasks: sortGoalTasks(sections.completed, _sort),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _buildTaskList(
    BuildContext context, {
    required String title,
    required List<Task> tasks,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            '$title (${tasks.length})',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        ...tasks.map(
          (Task task) => widget.isArchivedGoal
              ? GoalTaskReadOnlyTile(task: task)
              : TaskTile(
                  task: task,
                  showGoalContext: false,
                  onToggle: (bool completed) =>
                      _toggleTask(context, task, completed),
                  onReopen: () => _toggleTask(context, task, false),
                  onTap: () => _editTask(context, task),
                  onDelete: () {
                    final repository = ref.read(taskRepositoryProvider);
                    if (task.isCompleted) {
                      confirmAndArchiveTask(
                        context,
                        repository: repository,
                        task: task,
                      );
                    } else {
                      confirmAndDeleteTask(
                        context,
                        repository: repository,
                        task: task,
                      );
                    }
                  },
                ),
        ),
      ],
    );
  }

  Widget _emptyState({
    required String title,
    required String message,
    required bool clearCategory,
  }) {
    return Column(
      children: <Widget>[
        EmptyState(
          icon: Icons.checklist_outlined,
          title: title,
          message: message,
        ),
        if (clearCategory)
          TextButton(
            onPressed: () => setState(() => _planningFilter = null),
            child: const Text('Show all pending plans'),
          ),
      ],
    );
  }

  String _categoryLabel(GoalTaskPlanningCategory category) =>
      switch (category) {
        GoalTaskPlanningCategory.unplanned => 'Unplanned',
        GoalTaskPlanningCategory.today => 'Today',
        GoalTaskPlanningCategory.upcoming => 'Upcoming',
        GoalTaskPlanningCategory.overduePlan => 'Overdue plan',
      };

  Future<void> _editTask(BuildContext context, Task task) async {
    if (widget.isArchivedGoal || task.areDetailsLocked) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => TaskFormSheet(
        initialTask: task,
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
                  .update(
                    task.id,
                    TaskUpdate(
                      title: title,
                      description: description,
                      clearDescription: description == null,
                      priority: priority,
                      dueDate: dueDate,
                      clearDueDate: dueDate == null && task.dueDate != null,
                      plannedDate: plannedDate,
                      clearPlannedDate:
                          plannedDate == null && task.plannedDate != null,
                      goalId: goalId,
                      clearGoalId: goalId == null && task.goalId != null,
                    ),
                  );
            },
      ),
    );
  }

  Future<void> _toggleTask(
    BuildContext context,
    Task task,
    bool completed,
  ) async {
    if (widget.isArchivedGoal) return;
    try {
      final repository = ref.read(taskRepositoryProvider);
      if (completed) {
        await repository.complete(task.id);
      } else {
        await repository.reopen(task.id);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update task: $error')),
        );
      }
    }
  }
}

class GoalTaskReadOnlyTile extends StatelessWidget {
  const GoalTaskReadOnlyTile({
    super.key,
    required this.task,
    this.showRetentionStatus = false,
  });

  final Task task;
  final bool showRetentionStatus;

  @override
  Widget build(BuildContext context) {
    final String retainedStatus = !showRetentionStatus
        ? ''
        : task.deletedAt != null
        ? 'Deleted'
        : task.archivedAt != null
        ? 'Archived'
        : '';
    final String status = task.status == TaskStatus.completed
        ? 'Completed'
        : 'Pending';

    return Card(
      child: ListTile(
        leading: Icon(
          task.status == TaskStatus.completed
              ? Icons.check_circle_outline
              : Icons.radio_button_unchecked,
        ),
        title: Text(task.title),
        subtitle: task.description == null ? null : Text(task.description!),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(status),
            if (retainedStatus.isNotEmpty)
              Text(
                retainedStatus,
                style: Theme.of(context).textTheme.labelSmall,
              ),
          ],
        ),
      ),
    );
  }
}
