import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../goals/data/goal_providers.dart';
import '../../goals/domain/goal.dart';
import '../domain/task.dart';
import '../domain/task_repository.dart';

/// A bottom sheet for creating or editing a task.
class TaskFormSheet extends ConsumerStatefulWidget {
  const TaskFormSheet({
    super.key,
    this.initialTask,
    this.initialPlannedDate,
    this.initialGoalId,
    required this.onSave,
  });

  /// The task being edited, or `null` for a new task.
  final Task? initialTask;

  /// The plan date prefilled when creating a task.
  final DateTime? initialPlannedDate;

  /// The Goal preselected when creating a task from a Goal.
  final String? initialGoalId;

  /// Called with the validated task fields.
  final Future<void> Function({
    required String title,
    String? description,
    required TaskPriority priority,
    DateTime? dueDate,
    DateTime? plannedDate,
    String? goalId,
  })
  onSave;

  @override
  ConsumerState<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends ConsumerState<TaskFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late TaskPriority _priority;
  DateTime? _dueDate;
  DateTime? _plannedDate;
  String? _goalId;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.initialTask?.title ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.initialTask?.description ?? '',
    );
    _priority = widget.initialTask?.priority ?? TaskPriority.medium;
    _dueDate = widget.initialTask?.dueDate;
    _plannedDate = widget.initialTask?.plannedDate ?? widget.initialPlannedDate;
    _goalId = widget.initialTask?.goalId ?? widget.initialGoalId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        priority: _priority,
        dueDate: _dueDate,
        plannedDate: _plannedDate,
        goalId: _goalId,
      );
      if (mounted) {
        FocusScope.of(context).unfocus();
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = error is TaskPersistenceException
              ? 'Could not save the task. Please try again.'
              : error.toString();
        });
      }
    }
  }

  Future<void> _pickDueDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickPlannedDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _plannedDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _plannedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AsyncValue<List<Goal>> goalsAsync = ref.watch(goalListProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                _isEditing ? 'Edit task' : 'New task',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Title is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                minLines: 2,
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              _buildGoalSelector(goalsAsync),
              const SizedBox(height: 12),
              Text('Priority', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<TaskPriority>(
                segments: const <ButtonSegment<TaskPriority>>[
                  ButtonSegment<TaskPriority>(
                    value: TaskPriority.low,
                    label: Text('Low'),
                  ),
                  ButtonSegment<TaskPriority>(
                    value: TaskPriority.medium,
                    label: Text('Medium'),
                  ),
                  ButtonSegment<TaskPriority>(
                    value: TaskPriority.high,
                    label: Text('High'),
                  ),
                ],
                selected: <TaskPriority>{_priority},
                onSelectionChanged: (Set<TaskPriority> selection) {
                  setState(() => _priority = selection.first);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickPlannedDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        _plannedDate == null
                            ? 'Add plan date'
                            : 'Plan ${_plannedDate!.day}/${_plannedDate!.month}/${_plannedDate!.year}',
                      ),
                    ),
                  ),
                  if (_plannedDate != null) ...<Widget>[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() => _plannedDate = null),
                      icon: const Icon(Icons.clear),
                      tooltip: 'Clear plan date',
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDueDate,
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        _dueDate == null
                            ? 'Add due date'
                            : 'Due ${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}',
                      ),
                    ),
                  ),
                  if (_dueDate != null) ...<Widget>[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() => _dueDate = null),
                      icon: const Icon(Icons.clear),
                      tooltip: 'Clear due date',
                    ),
                  ],
                ],
              ),
              if (_errorMessage != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.error,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: const ValueKey<String>('task-form-save'),
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditing ? 'Save changes' : 'Create task'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoalSelector(AsyncValue<List<Goal>> goalsAsync) {
    final List<Goal> goals = goalsAsync.asData?.value ?? const <Goal>[];
    final List<Goal> activeGoals = goals
        .where((Goal goal) => goal.isActive)
        .toList();
    final bool selectedGoalIsActive = activeGoals.any(
      (Goal goal) => goal.id == _goalId,
    );
    final List<DropdownMenuItem<String?>> items = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(value: null, child: Text('No Goal')),
      ...activeGoals.map(
        (Goal goal) =>
            DropdownMenuItem<String?>(value: goal.id, child: Text(goal.title)),
      ),
    ];

    if (_goalId != null && !selectedGoalIsActive) {
      Goal? selectedGoal;
      for (final Goal goal in goals) {
        if (goal.id == _goalId) {
          selectedGoal = goal;
          break;
        }
      }
      final String unavailableLabel = selectedGoal == null
          ? 'Unavailable Goal'
          : selectedGoal.isArchived
          ? '${selectedGoal.title} (Archived)'
          : '${selectedGoal.title} (Completed)';
      items.add(
        DropdownMenuItem<String?>(
          value: _goalId,
          enabled: false,
          child: Text(unavailableLabel),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DropdownButtonFormField<String?>(
          key: const ValueKey<String>('task-goal-selector'),
          initialValue: _goalId,
          decoration: const InputDecoration(
            labelText: 'Goal (optional)',
            border: OutlineInputBorder(),
          ),
          items: items,
          onChanged: (String? goalId) => setState(() => _goalId = goalId),
        ),
        if (goalsAsync.isLoading)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: LinearProgressIndicator(),
          ),
        if (goalsAsync.hasError)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => ref.invalidate(goalListProvider),
              child: const Text('Could not load Goals. Retry'),
            ),
          ),
      ],
    );
  }
}
