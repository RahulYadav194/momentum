import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/application/reminder_notification_content.dart';
import 'package:momentum/features/reminders/domain/reminder_task_context_summary.dart';

void main() {
  const RuleBasedReminderNotificationContentProvider provider =
      RuleBasedReminderNotificationContentProvider();

  test('morning prefers planned-today task counts', () async {
    final ReminderNotificationContent singular = await provider.createContent(
      _context(windowId: 'morning_overview', plannedToday: 1),
    );
    final ReminderNotificationContent plural = await provider.createContent(
      _context(windowId: 'morning_overview', plannedToday: 2),
    );

    expect(singular.body, '1 task planned for today. Choose a first focus.');
    expect(plural.body, '2 tasks planned for today. Choose a first focus.');
  });

  test('morning does not imply unplanned tasks are due today', () async {
    final ReminderNotificationContent content = await provider.createContent(
      _context(
        windowId: 'morning_overview',
        eligiblePending: 2,
        plannedToday: 0,
      ),
    );

    expect(
      content.body,
      'Nothing is planned for today. Choose a first focus from your '
      '2 eligible pending tasks.',
    );
  });

  test('afternoon acknowledges reliable completed-today context', () async {
    final ReminderNotificationContent singular = await provider.createContent(
      _context(
        windowId: 'afternoon_progress',
        eligiblePending: 1,
        completedToday: 1,
      ),
    );
    final ReminderNotificationContent plural = await provider.createContent(
      _context(
        windowId: 'afternoon_progress',
        eligiblePending: 2,
        completedToday: 2,
      ),
    );

    expect(
      singular.body,
      'You completed 1 task today. 1 eligible pending task remains.',
    );
    expect(
      plural.body,
      'You completed 2 tasks today. 2 eligible pending tasks remain.',
    );
  });

  test(
    'afternoon uses neutral wording without reliable completion context',
    () async {
      final ReminderNotificationContent content = await provider.createContent(
        _context(
          windowId: 'afternoon_progress',
          eligiblePending: 1,
          completedToday: null,
        ),
      );

      expect(
        content.body,
        'A quick progress check: 1 eligible pending task remains. '
        'Choose one next step.',
      );
      expect(content.body, isNot(contains('completed')));
    },
  );

  test('evening mentions only actual overdue due dates', () async {
    final ReminderNotificationContent overdue = await provider.createContent(
      _context(windowId: 'evening_progress', overduePending: 1),
    );
    final ReminderNotificationContent noneOverdue = await provider
        .createContent(
          _context(windowId: 'evening_progress', overduePending: 0),
        );

    expect(
      overdue.body,
      '1 pending task is past its due date. Choose one manageable next step.',
    );
    expect(
      noneOverdue.body,
      'You have 1 eligible pending task to choose from. '
      'Take one manageable next step.',
    );
  });

  test('day wrap-up wording stays singular or plural and future-safe', () async {
    final ReminderNotificationContent singular = await provider.createContent(
      _context(windowId: 'day_wrap_up', eligiblePending: 1),
    );
    final ReminderNotificationContent plural = await provider.createContent(
      _context(windowId: 'day_wrap_up', eligiblePending: 2),
    );

    expect(
      singular.body,
      'Review your 1 eligible pending task and plan what to pick up tomorrow.',
    );
    expect(
      plural.body,
      'Review your 2 eligible pending tasks and plan what to pick up tomorrow.',
    );
    expect(singular.body, isNot(contains('left')));
  });

  test(
    'content generation errors use deterministic contextual fallback',
    () async {
      final ReminderNotificationContent content =
          await createSafeReminderNotificationContent(
            provider: _FailingContentProvider(),
            context: _context(
              windowId: 'afternoon_progress',
              completedToday: 1,
            ),
          );

      expect(
        content.body,
        'You completed 1 task today. 1 eligible pending task remains.',
      );
      expect(content.sourceIdentifier, 'rule_based_fallback');
      expect(content.isValid, isTrue);
    },
  );

  test('empty and overlong content use deterministic fallback', () async {
    for (final ReminderNotificationContent invalid
        in <ReminderNotificationContent>[
          _content(title: ' ', body: 'Useful body'),
          _content(title: 'Useful title', body: '\n'),
          _content(
            title: List<String>.filled(
              ReminderNotificationContent.maximumTitleLength + 1,
              'T',
            ).join(),
            body: 'Useful body',
          ),
          _content(
            title: 'Useful title',
            body: List<String>.filled(
              ReminderNotificationContent.maximumBodyLength + 1,
              'B',
            ).join(),
          ),
        ]) {
      final ReminderNotificationContent resolved =
          await createSafeReminderNotificationContent(
            provider: _StaticContentProvider(invalid),
            context: _context(windowId: 'day_wrap_up', eligiblePending: 2),
          );

      expect(
        resolved.body,
        'Review your 2 eligible pending tasks and plan what to pick up tomorrow.',
      );
      expect(resolved.sourceIdentifier, 'rule_based_fallback');
      expect(resolved.isValid, isTrue);
    }
  });
}

ReminderNotificationContext _context({
  required String windowId,
  int eligiblePending = 1,
  int plannedToday = 1,
  int overduePending = 0,
  int? completedToday,
}) => ReminderNotificationContext(
  windowId: windowId,
  localDateKey: '2026-12-06',
  taskContextSummary: ReminderTaskContextSummary(
    plannedTodayTaskCount: plannedToday,
    eligiblePendingTaskCount: eligiblePending,
    overduePendingTaskCount: overduePending,
    eligibleHighPriorityTaskCount: 0,
    completedTodayTaskCount: completedToday,
  ),
  createdAt: DateTime.utc(2026, 12, 6, 9),
);

ReminderNotificationContent _content({
  required String title,
  required String body,
}) => ReminderNotificationContent(
  title: title,
  body: body,
  category: ReminderNotificationContentCategory.taskCount,
  sourceIdentifier: 'test',
);

class _FailingContentProvider implements ReminderNotificationContentProvider {
  @override
  Future<ReminderNotificationContent> createContent(
    ReminderNotificationContext context,
  ) async {
    throw StateError('content unavailable');
  }
}

class _StaticContentProvider implements ReminderNotificationContentProvider {
  const _StaticContentProvider(this.content);

  final ReminderNotificationContent content;

  @override
  Future<ReminderNotificationContent> createContent(
    ReminderNotificationContext context,
  ) async => content;
}
