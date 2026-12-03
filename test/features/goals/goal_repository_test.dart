import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart' as db;
import 'package:momentum/features/goals/data/drift_goal_repository.dart';
import 'package:momentum/features/goals/domain/goal.dart';
import 'package:momentum/features/goals/domain/goal_history_event.dart';
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/domain/task.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late db.AppDatabase database;
  late DriftGoalRepository goalRepository;
  late DriftTaskRepository taskRepository;

  setUp(() {
    database = db.AppDatabase(NativeDatabase.memory());
    goalRepository = DriftGoalRepository(database);
    taskRepository = DriftTaskRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('creates a normalized active goal and records Created once', () async {
    final DateTime targetDate = DateTime(2027, 1, 15);
    final Goal goal = await goalRepository.create(
      GoalDraft(
        title: '  Learn Dart  ',
        description: '  Build a small app  ',
        targetDate: targetDate,
      ),
    );

    expect(goal.title, 'Learn Dart');
    expect(goal.description, 'Build a small app');
    expect(goal.targetDate, targetDate);
    expect(goal.status, GoalStatus.active);
    expect(goal.isActive, isTrue);
    final List<GoalHistoryEvent> history = await goalRepository
        .getHistoryForGoal(goal.id);
    expect(history, hasLength(1));
    expect(history.single.eventType, GoalHistoryEventType.created);
    expect(history.single.newStatus, GoalStatus.active);
  });

  test('rejects blank titles and normalizes blank descriptions', () async {
    await expectLater(
      goalRepository.create(const GoalDraft(title: ' \t ')),
      throwsA(isA<ArgumentError>()),
    );

    final Goal goal = await goalRepository.create(
      const GoalDraft(title: 'Goal', description: '  '),
    );
    expect(goal.description, isNull);
  });

  test('updates goal details and explicitly clears optional fields', () async {
    final Goal created = await goalRepository.create(
      GoalDraft(
        title: 'Original',
        description: 'Description',
        targetDate: DateTime(2027, 1, 1),
      ),
    );

    final Goal updated = await goalRepository.update(
      created.id,
      const GoalUpdate(
        title: '  Updated  ',
        clearDescription: true,
        clearTargetDate: true,
      ),
    );

    expect(updated.title, 'Updated');
    expect(updated.description, isNull);
    expect(updated.targetDate, isNull);
    expect(
      (await goalRepository.getHistoryForGoal(
        created.id,
      )).map((GoalHistoryEvent event) => event.eventType),
      <GoalHistoryEventType>[GoalHistoryEventType.created],
    );
  });

  test(
    'lifecycle transitions are idempotent and never modify associated tasks',
    () async {
      final Goal created = await goalRepository.create(
        const GoalDraft(title: 'Ship a project'),
      );
      final Task task = await taskRepository.create(
        TaskDraft(title: 'Write tests', goalId: created.id),
      );
      final Task persistedTask = (await taskRepository.getById(task.id))!;

      final Goal completed = await goalRepository.complete(created.id);
      final Goal completedAgain = await goalRepository.complete(created.id);
      expect(completed.status, GoalStatus.completed);
      expect(completed.completedAt, isNotNull);
      expect(completedAgain.completedAt, completed.completedAt);

      final Goal reopened = await goalRepository.reopen(created.id);
      final Goal reopenedAgain = await goalRepository.reopen(created.id);
      expect(reopened.status, GoalStatus.active);
      expect(reopened.completedAt, isNull);
      expect(reopenedAgain.status, GoalStatus.active);

      final Goal completedAgainAfterReopen = await goalRepository.complete(
        created.id,
      );
      final Goal archived = await goalRepository.archive(created.id);
      final Goal archivedAgain = await goalRepository.archive(created.id);
      expect(archived.status, GoalStatus.completed);
      expect(archived.completedAt, completedAgainAfterReopen.completedAt);
      expect(archived.isArchived, isTrue);
      expect(archivedAgain.archivedAt, archived.archivedAt);

      final Goal restored = await goalRepository.restore(created.id);
      final Goal restoredAgain = await goalRepository.restore(created.id);
      expect(restored.status, GoalStatus.completed);
      expect(restored.isArchived, isFalse);
      expect(restoredAgain.status, GoalStatus.completed);

      final List<GoalHistoryEvent> history = await goalRepository
          .getHistoryForGoal(created.id);
      expect(
        history.map((GoalHistoryEvent event) => event.eventType),
        unorderedEquals(<GoalHistoryEventType>[
          GoalHistoryEventType.created,
          GoalHistoryEventType.completed,
          GoalHistoryEventType.reopened,
          GoalHistoryEventType.completed,
          GoalHistoryEventType.archived,
          GoalHistoryEventType.restored,
        ]),
      );
      expect((await taskRepository.getById(task.id)), persistedTask);
    },
  );

  test('archived goals cannot be edited or completed until restored', () async {
    final Goal created = await goalRepository.create(
      const GoalDraft(title: 'Reference goal'),
    );
    await goalRepository.archive(created.id);

    await expectLater(
      goalRepository.update(created.id, const GoalUpdate(title: 'Changed')),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      goalRepository.complete(created.id),
      throwsA(isA<StateError>()),
    );
  });
}
