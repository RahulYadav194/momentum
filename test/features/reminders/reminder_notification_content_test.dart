import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/application/reminder_notification_content.dart';

void main() {
  const RuleBasedReminderNotificationContentProvider provider =
      RuleBasedReminderNotificationContentProvider();

  const Map<String, String> singularBodies = <String, String>{
    'morning_overview':
        'You have 1 task pending. Let\'s plan a productive day!',
    'afternoon_progress': '1 task is still pending. Pick it and make progress.',
    'evening_progress': 'You have 1 task remaining. Make one focused push.',
    'day_wrap_up': 'You have 1 task left. Review it and plan tomorrow.',
  };

  const Map<String, String> pluralBodies = <String, String>{
    'morning_overview':
        'You have 2 tasks pending. Let\'s plan a productive day!',
    'afternoon_progress':
        '2 tasks are still pending. Pick one and make progress.',
    'evening_progress': 'You have 2 tasks remaining. Make one focused push.',
    'day_wrap_up': 'You have 2 tasks left. Review them and plan tomorrow.',
  };

  for (final String windowId in singularBodies.keys) {
    test('$windowId uses correct singular wording', () async {
      final ReminderNotificationContent content = await provider.createContent(
        _context(windowId: windowId, count: 1),
      );

      expect(content.body, singularBodies[windowId]);
      expect(content.isValid, isTrue);
    });

    test('$windowId uses correct plural wording and count', () async {
      final ReminderNotificationContent content = await provider.createContent(
        _context(windowId: windowId, count: 2),
      );

      expect(content.body, pluralBodies[windowId]);
      expect(content.isValid, isTrue);
    });
  }

  test('larger counts appear without singular wording', () async {
    for (final String windowId in singularBodies.keys) {
      final ReminderNotificationContent content = await provider.createContent(
        _context(windowId: windowId, count: 27),
      );

      expect(content.body, contains('27'));
      expect(content.body, isNot(contains('27 task ')));
      expect(content.body, isNot(contains('27 task.')));
    }
  });

  test('content-generation errors use deterministic fallback', () async {
    final ReminderNotificationContent content =
        await createSafeReminderNotificationContent(
          provider: _FailingContentProvider(),
          context: _context(windowId: 'afternoon_progress', count: 1),
        );

    expect(content.body, '1 task is still pending. Pick it and make progress.');
    expect(content.sourceIdentifier, 'rule_based_fallback');
    expect(content.isValid, isTrue);
  });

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
            context: _context(windowId: 'day_wrap_up', count: 2),
          );

      expect(
        resolved.body,
        'You have 2 tasks left. Review them and plan tomorrow.',
      );
      expect(resolved.sourceIdentifier, 'rule_based_fallback');
      expect(resolved.isValid, isTrue);
    }
  });
}

ReminderNotificationContext _context({
  required String windowId,
  required int count,
}) => ReminderNotificationContext(
  windowId: windowId,
  localDateKey: '2026-12-06',
  pendingTaskCount: count,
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
