import 'package:momentum/core/database/tables/goals.dart' show GoalStatus;

export 'package:momentum/core/database/tables/goals.dart' show GoalStatus;

/// A longer-term objective that can organize related tasks.
class Goal {
  const Goal({
    required this.id,
    required this.title,
    this.description,
    this.targetDate,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.archivedAt,
  });

  final String id;
  final String title;
  final String? description;
  final DateTime? targetDate;
  final GoalStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The most recent time this goal was completed, if currently completed.
  final DateTime? completedAt;

  /// When the goal was archived, if it has been archived.
  final DateTime? archivedAt;

  bool get isActive => status == GoalStatus.active && archivedAt == null;
  bool get isCompleted => status == GoalStatus.completed;
  bool get isArchived => archivedAt != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Goal &&
          id == other.id &&
          title == other.title &&
          description == other.description &&
          targetDate == other.targetDate &&
          status == other.status &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          completedAt == other.completedAt &&
          archivedAt == other.archivedAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    targetDate,
    status,
    createdAt,
    updatedAt,
    completedAt,
    archivedAt,
  );
}

/// Input for creating a goal.
class GoalDraft {
  const GoalDraft({required this.title, this.description, this.targetDate});

  final String title;
  final String? description;
  final DateTime? targetDate;
}

/// Partial update for a goal's editable details.
class GoalUpdate {
  const GoalUpdate({
    this.title,
    this.description,
    this.clearDescription = false,
    this.targetDate,
    this.clearTargetDate = false,
  });

  final String? title;
  final String? description;
  final bool clearDescription;
  final DateTime? targetDate;
  final bool clearTargetDate;
}
