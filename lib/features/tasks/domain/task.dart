import 'package:momentum/core/database/tables/tasks.dart'
    show TaskPriority, TaskStatus;

export 'package:momentum/core/database/tables/tasks.dart'
    show TaskPriority, TaskStatus;

/// A task in the user's personal task list.
///
/// This is the domain model used throughout the application. It is deliberately
/// decoupled from the Drift row model so that the domain layer does not depend
/// on the persistence layer.
class Task {
  const Task({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.plannedDate,
    this.goalId,
    this.deletedAt,
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  /// Locally generated stable identifier (UUID v4).
  final String id;

  /// The task title, already trimmed of surrounding whitespace.
  final String title;

  /// Optional free-form description.
  final String? description;

  /// Lifecycle state of the task.
  final TaskStatus status;

  /// Relative importance of the task.
  final TaskPriority priority;

  /// Optional local deadline.
  final DateTime? dueDate;

  /// Optional planned work date.
  final DateTime? plannedDate;

  /// Optional Goal providing context for this task.
  final String? goalId;

  /// When the task was soft-deleted, if ever.
  final DateTime? deletedAt;

  /// When the task was archived, if ever.
  final DateTime? archivedAt;

  /// When the task was first created.
  final DateTime createdAt;

  /// When the task was last modified.
  final DateTime updatedAt;

  /// When the task was marked as completed, if ever.
  final DateTime? completedAt;

  /// Whether the task has been completed.
  bool get isCompleted => status == TaskStatus.completed;

  /// Whether this task has been archived out of active task views.
  bool get isArchived => archivedAt != null;

  /// Whether this task's details are immutable after a completion.
  bool get areDetailsLocked => isCompleted || completedAt != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Task &&
          id == other.id &&
          title == other.title &&
          description == other.description &&
          status == other.status &&
          priority == other.priority &&
          dueDate == other.dueDate &&
          plannedDate == other.plannedDate &&
          goalId == other.goalId &&
          deletedAt == other.deletedAt &&
          archivedAt == other.archivedAt &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          completedAt == other.completedAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    status,
    priority,
    dueDate,
    plannedDate,
    goalId,
    deletedAt,
    archivedAt,
    createdAt,
    updatedAt,
    completedAt,
  );

  @override
  String toString() =>
      'Task(id: $id, title: $title, status: $status, priority: $priority)';
}

/// Input for creating a new task.
///
/// Only [title] is required; the remaining fields are optional and fall back
/// to sensible defaults when omitted.
class TaskDraft {
  const TaskDraft({
    required this.title,
    this.description,
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.plannedDate,
    this.goalId,
  });

  /// The task title. Surrounding whitespace is trimmed by the repository.
  final String title;

  /// Optional free-form description.
  final String? description;

  /// Relative importance. Defaults to [TaskPriority.medium].
  final TaskPriority priority;

  /// Optional local deadline.
  final DateTime? dueDate;

  /// Optional planned work date.
  final DateTime? plannedDate;

  /// Optional Goal providing context for this task.
  final String? goalId;
}

/// Partial update for an existing task.
///
/// A `null` value for a field means "leave it unchanged". The boolean flags
/// [clearDescription] and [clearDueDate] allow explicitly clearing those
/// optional fields, since `null` alone is ambiguous.
class TaskUpdate {
  const TaskUpdate({
    this.title,
    this.description,
    this.clearDescription = false,
    this.priority,
    this.dueDate,
    this.clearDueDate = false,
    this.plannedDate,
    this.clearPlannedDate = false,
    this.goalId,
    this.clearGoalId = false,
    this.status,
  });

  /// New title. Surrounding whitespace is trimmed by the repository.
  final String? title;

  /// New description.
  final String? description;

  /// When true, clears the description regardless of [description].
  final bool clearDescription;

  /// New priority.
  final TaskPriority? priority;

  /// New due date.
  final DateTime? dueDate;

  /// When true, clears the due date regardless of [dueDate].
  final bool clearDueDate;

  /// New planned date.
  final DateTime? plannedDate;

  /// When true, clears the planned date regardless of [plannedDate].
  final bool clearPlannedDate;

  /// New Goal ID. A `null` value leaves the current assignment unchanged.
  final String? goalId;

  /// When true, removes the Goal assignment regardless of [goalId].
  final bool clearGoalId;

  /// A requested status change is rejected by repositories. Use the dedicated
  /// `complete` and `reopen` lifecycle methods instead.
  final TaskStatus? status;
}
