import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/goals/domain/goal.dart';

void main() {
  final DateTime now = DateTime(2026, 11, 28);

  test('archive state is independent of active and completed status', () {
    final Goal active = Goal(
      id: 'active',
      title: 'Active',
      status: GoalStatus.active,
      createdAt: now,
      updatedAt: now,
    );
    final Goal completedAndArchived = Goal(
      id: 'completed-archived',
      title: 'Completed and archived',
      status: GoalStatus.completed,
      createdAt: now,
      updatedAt: now,
      completedAt: now,
      archivedAt: now,
    );

    expect(active.isActive, isTrue);
    expect(active.isCompleted, isFalse);
    expect(active.isArchived, isFalse);
    expect(completedAndArchived.isActive, isFalse);
    expect(completedAndArchived.isCompleted, isTrue);
    expect(completedAndArchived.isArchived, isTrue);
  });
}
