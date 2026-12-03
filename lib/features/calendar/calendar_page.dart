import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import '../../shared/widgets/async_state.dart';
import '../../shared/widgets/empty_state.dart';
import '../goals/data/goal_providers.dart';
import '../goals/domain/goal.dart';
import '../tasks/data/task_providers.dart';
import '../tasks/domain/task.dart';
import '../tasks/domain/task_history_entry.dart';
import '../tasks/domain/task_history_event.dart';
import '../tasks/domain/task_repository.dart';
import '../tasks/presentation/task_form_sheet.dart';
import '../tasks/presentation/task_metadata.dart';
import 'domain/calendar_agenda.dart';

final calendarHistoryProvider = StreamProvider<List<TaskHistoryEntry>>((ref) {
  final TaskRepository repository = ref.watch(taskRepositoryProvider);
  return repository.watchAllHistoryWithTaskTitles();
});

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  late DateTime _month;
  late DateTime _selected;

  DateTime get _now => widget.clock?.call() ?? DateTime.now();

  void _changeMonth(int offset) {
    final DateTime month = DateTime(_month.year, _month.month + offset);
    final int lastDay = DateTime(month.year, month.month + 1, 0).day;
    final int day = _selected.day < lastDay ? _selected.day : lastDay;
    setState(() {
      _month = month;
      _selected = DateTime(month.year, month.month, day);
    });
  }

  @override
  void initState() {
    super.initState();
    final DateTime today = calendarDateOnly(_now);
    _month = DateTime(today.year, today.month);
    _selected = today;
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<TaskHistoryEntry>> historyAsync = ref.watch(
      calendarHistoryProvider,
    );
    final AsyncValue<List<Task>> tasksAsync = ref.watch(taskListProvider);
    final AsyncValue<List<Goal>> goalsAsync = ref.watch(goalListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createTask,
        icon: const Icon(Icons.add),
        label: const Text('Plan task'),
      ),
      body: _buildCalendar(context, tasksAsync, historyAsync, goalsAsync),
    );
  }

  Widget _buildCalendar(
    BuildContext context,
    AsyncValue<List<Task>> tasksAsync,
    AsyncValue<List<TaskHistoryEntry>> historyAsync,
    AsyncValue<List<Goal>> goalsAsync,
  ) {
    final List<Task> tasks = tasksAsync.value ?? const <Task>[];
    final List<TaskHistoryEntry> historyEntries =
        historyAsync.value ?? const <TaskHistoryEntry>[];
    final List<DateTime> dates = calendarMonthDates(_month);
    final double textScale = MediaQuery.textScalerOf(context).scale(1);
    final double cellExtent = _CalendarDateCell.minimumExtent;
    final List<TaskHistoryEvent> events = historyEntries
        .map((TaskHistoryEntry entry) => entry.event)
        .toList(growable: false);
    final Map<String, String> historyTitles = <String, String>{
      for (final TaskHistoryEntry entry in historyEntries)
        if (entry.taskTitle != null) entry.event.taskId: entry.taskTitle!,
    };
    final Map<String, Goal> historyGoals = <String, Goal>{
      for (final Goal goal in goalsAsync.asData?.value ?? const <Goal>[])
        goal.id: goal,
    };
    final Widget? taskStatus = tasksAsync.when(
      data: (List<Task> _) => null,
      loading: () => const AsyncLoadingState(message: 'Loading tasks'),
      error: (Object error, StackTrace stackTrace) => AsyncErrorState(
        message: 'Could not load tasks. Please try again.',
        retryLabel: 'Retry tasks',
        onRetry: () => ref.invalidate(taskListProvider),
      ),
    );
    final Widget? historyStatus = historyAsync.when(
      data: (List<TaskHistoryEntry> _) => null,
      loading: () => const AsyncLoadingState(message: 'Loading history'),
      error: (Object error, StackTrace stackTrace) => AsyncErrorState(
        message: 'Could not load history. Please try again.',
        retryLabel: 'Retry history',
        onRetry: () => ref.invalidate(calendarHistoryProvider),
      ),
    );
    final bool canShowEmptyState =
        tasksAsync.hasValue &&
        historyAsync.hasValue &&
        !tasksAsync.isLoading &&
        !historyAsync.isLoading &&
        !tasksAsync.hasError &&
        !historyAsync.hasError;
    final CalendarAgenda agenda = buildCalendarAgenda(
      selectedDate: _selected,
      tasks: tasks,
      events: events,
    );

    final Widget calendarHeader = Column(
      children: <Widget>[
        _MonthHeader(
          month: _month,
          onPrev: () => _changeMonth(-1),
          onNext: () => _changeMonth(1),
          onToday: () {
            final DateTime today = calendarDateOnly(_now);
            setState(() {
              _month = DateTime(today.year, today.month);
              _selected = today;
            });
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: const <Widget>[
              Expanded(child: Center(child: Text('Mon'))),
              Expanded(child: Center(child: Text('Tue'))),
              Expanded(child: Center(child: Text('Wed'))),
              Expanded(child: Center(child: Text('Thu'))),
              Expanded(child: Center(child: Text('Fri'))),
              Expanded(child: Center(child: Text('Sat'))),
              Expanded(child: Center(child: Text('Sun'))),
            ],
          ),
        ),
        SizedBox(
          height: 6 * cellExtent,
          child: GridView.builder(
            key: const ValueKey<String>('calendar-month-grid'),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: DateTime.daysPerWeek,
              mainAxisExtent: cellExtent,
            ),
            itemCount: dates.length,
            itemBuilder: (BuildContext context, int index) {
              final DateTime date = dates[index];
              return _CalendarDateCell(
                date: date,
                today: _now,
                selected: _selected,
                isInDisplayedMonth:
                    date.year == _month.year && date.month == _month.month,
                indicators: calendarIndicatorsForDate(
                  date: date,
                  tasks: tasks,
                  events: events,
                ),
                showTaskCounts: tasksAsync.hasValue,
                showHistoryCounts: historyAsync.hasValue,
                onSelect: () => setState(() {
                  _selected = date;
                  _month = DateTime(date.year, date.month);
                }),
              );
            },
          ),
        ),
      ],
    );

    final Widget agendaView = _DayAgenda(
      selectedDate: _selected,
      agenda: agenda,
      historyTitles: historyTitles,
      historyGoals: historyGoals,
      taskStatus: taskStatus,
      historyStatus: historyStatus,
      canShowEmptyState: canShowEmptyState,
      onCreate: _createTask,
      onEdit: _editTask,
      onToggle: _toggleTask,
      onReopen: (Task task) => _toggleTask(task, false),
    );
    if (textScale > 1.5) {
      return Column(
        children: <Widget>[
          Expanded(
            flex: 1,
            child: SingleChildScrollView(child: calendarHeader),
          ),
          const Divider(height: 1),
          Expanded(flex: 2, child: agendaView),
        ],
      );
    }

    return Column(
      children: <Widget>[
        calendarHeader,
        const Divider(height: 1),
        Expanded(child: agendaView),
      ],
    );
  }

  Future<void> _createTask() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => TaskFormSheet(
        initialPlannedDate: _selected,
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

  Future<void> _editTask(Task task) async {
    if (task.areDetailsLocked) return;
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

  Future<void> _toggleTask(Task task, bool completed) async {
    try {
      final TaskRepository repository = ref.read(taskRepositoryProvider);
      if (completed) {
        await repository.complete(task.id);
      } else {
        await repository.reopen(task.id);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update task: $error')),
        );
      }
    }
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.onPrev,
    required this.onNext,
    required this.onToday,
  });

  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    const List<String> names = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: onPrev,
            tooltip: 'Previous month',
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Center(
              child: Text(
                '${names[month.month - 1]} ${month.year}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            tooltip: 'Next month',
            icon: const Icon(Icons.chevron_right),
          ),
          TextButton(onPressed: onToday, child: const Text('Today')),
        ],
      ),
    );
  }
}

class _CalendarDateCell extends StatelessWidget {
  const _CalendarDateCell({
    required this.date,
    required this.today,
    required this.selected,
    required this.isInDisplayedMonth,
    required this.indicators,
    required this.showTaskCounts,
    required this.showHistoryCounts,
    required this.onSelect,
  });

  static const double minimumExtent = 48;

  final DateTime date;
  final DateTime today;
  final DateTime selected;
  final bool isInDisplayedMonth;
  final CalendarDateIndicators indicators;
  final bool showTaskCounts;
  final bool showHistoryCounts;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isToday = isSameCalendarDate(today, date);
    final bool isSelected = isSameCalendarDate(selected, date);
    final String fullDate = MaterialLocalizations.of(
      context,
    ).formatFullDate(date);
    final List<String> semanticParts = <String>[fullDate];
    if (isToday) semanticParts.add('today');
    if (showTaskCounts) {
      semanticParts.add(
        '${indicators.plannedTaskCount} planned '
        '${indicators.plannedTaskCount == 1 ? 'task' : 'tasks'}',
      );
      semanticParts.add(
        '${indicators.dueTaskCount} due '
        '${indicators.dueTaskCount == 1 ? 'task' : 'tasks'}',
      );
    }
    if (showHistoryCounts) {
      semanticParts.add(
        '${indicators.historyEventCount} history '
        '${indicators.historyEventCount == 1 ? 'event' : 'events'}',
      );
    }

    return Semantics(
      key: ValueKey<String>(
        'calendar-date-${date.year}-${date.month}-${date.day}',
      ),
      label: semanticParts.join(', '),
      button: true,
      selected: isSelected,
      onTap: onSelect,
      child: ExcludeSemantics(
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onSelect,
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isSelected ? colors.primaryContainer : null,
              shape: BoxShape.circle,
              border: isToday ? Border.all(color: colors.primary) : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${date.day}',
                    maxLines: 1,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: isSelected || isToday
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: !isInDisplayedMonth
                          ? colors.onSurfaceVariant
                          : isSelected
                          ? colors.onPrimaryContainer
                          : null,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (indicators.hasPlannedTasks)
                        _ActivityDot(
                          key: ValueKey<String>(
                            'calendar-planned-indicator-${date.year}-${date.month}-${date.day}',
                          ),
                          color: colors.primary,
                        ),
                      if (indicators.hasDueTasks)
                        _ActivityDot(
                          key: ValueKey<String>(
                            'calendar-due-indicator-${date.year}-${date.month}-${date.day}',
                          ),
                          color: colors.error,
                        ),
                      if (indicators.hasHistory)
                        _ActivityDot(
                          key: ValueKey<String>(
                            'calendar-history-indicator-${date.year}-${date.month}-${date.day}',
                          ),
                          color: colors.onSurfaceVariant,
                          outlined: true,
                        ),
                    ],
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

class _ActivityDot extends StatelessWidget {
  const _ActivityDot({super.key, required this.color, this.outlined = false});

  final Color color;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Container(
    width: 5,
    height: 5,
    margin: const EdgeInsets.symmetric(horizontal: 1),
    decoration: BoxDecoration(
      color: outlined ? null : color,
      border: outlined ? Border.all(color: color) : null,
      shape: BoxShape.circle,
    ),
  );
}

class _DayAgenda extends StatelessWidget {
  const _DayAgenda({
    required this.selectedDate,
    required this.agenda,
    required this.historyTitles,
    required this.historyGoals,
    required this.taskStatus,
    required this.historyStatus,
    required this.canShowEmptyState,
    required this.onCreate,
    required this.onEdit,
    required this.onToggle,
    required this.onReopen,
  });

  final DateTime selectedDate;
  final CalendarAgenda agenda;
  final Map<String, String> historyTitles;
  final Map<String, Goal> historyGoals;
  final Widget? taskStatus;
  final Widget? historyStatus;
  final bool canShowEmptyState;
  final VoidCallback onCreate;
  final ValueChanged<Task> onEdit;
  final void Function(Task task, bool completed) onToggle;
  final ValueChanged<Task> onReopen;

  @override
  Widget build(BuildContext context) {
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      context,
    );

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  localizations.formatFullDate(selectedDate),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (agenda.plannedTasks.isNotEmpty ||
                  agenda.dueTasks.isNotEmpty ||
                  agenda.missedTasks.isNotEmpty)
                Text(
                  '${agenda.plannedTasks.length + agenda.dueTasks.length + agenda.missedTasks.length} tasks',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
        Expanded(
          child: canShowEmptyState && agenda.isEmpty
              ? EmptyState(
                  icon: Icons.event_available_outlined,
                  title: 'Nothing scheduled for this date',
                  message: 'No tasks or history are recorded for this date.',
                  action: TextButton.icon(
                    onPressed: onCreate,
                    icon: const Icon(Icons.add),
                    label: const Text('Plan a task'),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: <Widget>[
                    if (taskStatus != null) taskStatus!,
                    if (historyStatus != null) historyStatus!,
                    _taskSection(
                      context,
                      title: 'Planned',
                      icon: Icons.event_note_outlined,
                      tasks: agenda.plannedTasks,
                    ),
                    _taskSection(
                      context,
                      title: 'Due',
                      icon: Icons.flag_outlined,
                      tasks: agenda.dueTasks,
                    ),
                    _taskSection(
                      context,
                      title: 'Missed plans',
                      icon: Icons.history_toggle_off,
                      tasks: agenda.missedTasks,
                    ),
                    if (agenda.historyEvents.isNotEmpty)
                      _historySection(context)
                    else if (historyStatus == null)
                      _emptyHistorySection(context),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _taskSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Task> tasks,
  }) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color color = title == 'Due' ? colors.error : colors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(width: 6),
              Text(
                '${tasks.length}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        ...tasks.map(
          (Task task) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: Card(
              color: color.withAlpha(14),
              child: ListTile(
                dense: true,
                onTap: task.areDetailsLocked ? null : () => onEdit(task),
                leading: Checkbox(
                  value: task.isCompleted,
                  semanticLabel: task.isCompleted
                      ? 'Completed ${task.title}'
                      : 'Mark ${task.title} as complete',
                  onChanged: task.isCompleted
                      ? null
                      : (bool? value) => onToggle(task, value ?? false),
                ),
                title: Text(
                  task.title,
                  style: task.isCompleted
                      ? const TextStyle(decoration: TextDecoration.lineThrough)
                      : null,
                ),
                subtitle: TaskMetadata(task: task),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      task.isCompleted ? 'Done' : 'Open',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: task.isCompleted
                            ? colors.onSurfaceVariant
                            : color,
                      ),
                    ),
                    if (task.areDetailsLocked) ...<Widget>[
                      const SizedBox(width: 8),
                      const Tooltip(
                        message: 'Task details locked after completion',
                        child: Icon(Icons.lock_outline, size: 16),
                      ),
                    ],
                    if (task.isCompleted)
                      IconButton(
                        onPressed: () => onReopen(task),
                        tooltip: 'Reopen ${task.title}',
                        icon: const Icon(Icons.undo),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _historySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _historyHeading(context),
        ...agenda.historyEvents.map((TaskHistoryEvent event) {
          final String title = historyTitles[event.taskId] ?? 'Deleted task';
          final String label = switch (event.eventType) {
            TaskHistoryEventType.created => 'Created',
            TaskHistoryEventType.planned => 'Planned',
            TaskHistoryEventType.rescheduled => 'Plan changed',
            TaskHistoryEventType.deadlineChanged => 'Deadline changed',
            TaskHistoryEventType.completed => 'Completed',
            TaskHistoryEventType.reopened => 'Reopened',
            TaskHistoryEventType.deleted => 'Deleted',
            TaskHistoryEventType.archived => 'Archived',
            TaskHistoryEventType.goalChanged => 'Goal changed',
          };
          final String? goalContext =
              event.eventType == TaskHistoryEventType.goalChanged
              ? '${_goalLabel(event.previousGoalId)} → '
                    '${_goalLabel(event.newGoalId)}'
              : event.eventType == TaskHistoryEventType.created &&
                    event.newGoalId != null
              ? 'Goal: ${_goalLabel(event.newGoalId)}'
              : null;
          final TimeOfDay time = TimeOfDay(
            hour: event.occurredAt.hour,
            minute: event.occurredAt.minute,
          );
          return ListTile(
            dense: true,
            leading: const Icon(Icons.history, size: 18),
            title: Text(
              '$label · ${MaterialLocalizations.of(context).formatTimeOfDay(time)}',
            ),
            subtitle: Text(
              goalContext == null ? title : '$title · $goalContext',
            ),
          );
        }),
      ],
    );
  }

  String _goalLabel(String? goalId) {
    if (goalId == null) return 'No Goal';
    final Goal? goal = historyGoals[goalId];
    if (goal == null) return 'Unavailable Goal';
    if (goal.isArchived) return '${goal.title} (Archived)';
    if (goal.isCompleted) return '${goal.title} (Completed)';
    return goal.title;
  }

  Widget _emptyHistorySection(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      _historyHeading(context),
      Padding(
        padding: const EdgeInsets.fromLTRB(42, 4, 16, 12),
        child: Text(
          'No history recorded for this date.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ],
  );

  Widget _historyHeading(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Row(
      children: <Widget>[
        Icon(
          Icons.history,
          size: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Text('History', style: Theme.of(context).textTheme.titleSmall),
      ],
    ),
  );
}
