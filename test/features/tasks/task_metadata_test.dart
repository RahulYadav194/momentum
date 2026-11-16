import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/presentation/task_metadata.dart';

void main() {
  testWidgets('shows only the planned date when only a plan exists', (
    tester,
  ) async {
    final DateTime plannedDate = DateTime(2026, 10, 26);
    await _pumpMetadata(tester, _task(id: 'planned', plannedDate: plannedDate));

    final MaterialLocalizations localizations = _localizations(tester);
    expect(
      find.text('Planned ${localizations.formatMediumDate(plannedDate)}'),
      findsOneWidget,
    );
    expect(find.textContaining('Due '), findsNothing);
  });

  testWidgets('shows only the due date when only a deadline exists', (
    tester,
  ) async {
    final DateTime dueDate = DateTime(2026, 10, 28);
    await _pumpMetadata(tester, _task(id: 'due', dueDate: dueDate));

    final MaterialLocalizations localizations = _localizations(tester);
    expect(
      find.text('Due ${localizations.formatMediumDate(dueDate)}'),
      findsOneWidget,
    );
    expect(find.textContaining('Planned '), findsNothing);
  });

  testWidgets('shows different plan and due dates independently', (
    tester,
  ) async {
    final DateTime plannedDate = DateTime(2026, 10, 26);
    final DateTime dueDate = DateTime(2026, 10, 28);
    await _pumpMetadata(
      tester,
      _task(
        id: 'both',
        plannedDate: plannedDate,
        dueDate: dueDate,
        priority: TaskPriority.high,
      ),
    );

    final MaterialLocalizations localizations = _localizations(tester);
    expect(
      find.text('Planned ${localizations.formatMediumDate(plannedDate)}'),
      findsOneWidget,
    );
    expect(
      find.text('Due ${localizations.formatMediumDate(dueDate)}'),
      findsOneWidget,
    );
    expect(find.text('High'), findsOneWidget);
    expect(
      tester
          .getSemantics(
            find.byKey(const ValueKey<String>('task-priority-both')),
          )
          .getSemanticsData()
          .label,
      'High priority',
    );
  });

  testWidgets('shows priority without empty date metadata', (tester) async {
    await _pumpMetadata(tester, _task(id: 'no-dates'));

    expect(find.textContaining('Planned '), findsNothing);
    expect(find.textContaining('Due '), findsNothing);
    expect(find.text('Medium'), findsOneWidget);
  });

  testWidgets('metadata wraps on narrow layouts with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(240, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (BuildContext context, Widget? child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SizedBox(
            width: 200,
            child: TaskMetadata(
              task: _task(
                id: 'narrow',
                plannedDate: DateTime(2026, 10, 26),
                dueDate: DateTime(2026, 10, 28),
                priority: TaskPriority.high,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Planned '), findsOneWidget);
    expect(find.textContaining('Due '), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
  });
}

Future<void> _pumpMetadata(WidgetTester tester, Task task) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: TaskMetadata(task: task)),
    ),
  );
}

MaterialLocalizations _localizations(WidgetTester tester) =>
    MaterialLocalizations.of(tester.element(find.byType(TaskMetadata)));

Task _task({
  required String id,
  DateTime? plannedDate,
  DateTime? dueDate,
  TaskPriority priority = TaskPriority.medium,
}) {
  final DateTime now = DateTime(2026, 10, 1);
  return Task(
    id: id,
    title: 'Metadata task',
    status: TaskStatus.pending,
    priority: priority,
    plannedDate: plannedDate,
    dueDate: dueDate,
    createdAt: now,
    updatedAt: now,
  );
}
