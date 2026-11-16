import 'task_history_event.dart';

/// A history event projected with the task's current title, when available.
class TaskHistoryEntry {
  const TaskHistoryEntry({required this.event, required this.taskTitle});

  final TaskHistoryEvent event;
  final String? taskTitle;
}
