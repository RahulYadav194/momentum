import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart' hide Task;
import 'package:momentum/features/tasks/data/drift_task_repository.dart';
import 'package:momentum/features/tasks/domain/task.dart';

void main() {
  late AppDatabase database;
  late DriftTaskRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftTaskRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'counts distinct currently completed tasks and includes archived tasks',
    () async {
      final Task reopenedAndCompleted = await repository.create(
        const TaskDraft(title: 'First task'),
      );
      await repository.complete(reopenedAndCompleted.id);
      await repository.reopen(reopenedAndCompleted.id);
      await repository.complete(reopenedAndCompleted.id);

      final Task archivedAfterCompletion = await repository.create(
        const TaskDraft(title: 'Second task'),
      );
      await repository.complete(archivedAfterCompletion.id);
      await repository.archive(archivedAfterCompletion.id);

      final int count = await repository.countCompletedTasksBetween(
        startInclusive: DateTime.now().subtract(const Duration(days: 1)),
        endExclusive: DateTime.now().add(const Duration(days: 1)),
      );

      expect(count, 2);
    },
  );

  test('excludes tasks reopened after a completion event', () async {
    final Task task = await repository.create(const TaskDraft(title: 'Reopen'));
    await repository.complete(task.id);
    await repository.reopen(task.id);

    final int count = await repository.countCompletedTasksBetween(
      startInclusive: DateTime.now().subtract(const Duration(days: 1)),
      endExclusive: DateTime.now().add(const Duration(days: 1)),
    );

    expect(count, 0);
  });
}
