import 'dart:developer' as developer;

enum ReminderNotificationContentCategory {
  taskCount,
  taskSpecific,
  encouragement,
}

class ReminderNotificationContext {
  const ReminderNotificationContext({
    required this.windowId,
    required this.localDateKey,
    required this.pendingTaskCount,
    required this.createdAt,
  }) : assert(pendingTaskCount >= 0);

  final String windowId;
  final String localDateKey;
  final int pendingTaskCount;
  final DateTime createdAt;
}

class ReminderNotificationContent {
  const ReminderNotificationContent({
    required this.title,
    required this.body,
    required this.category,
    required this.sourceIdentifier,
    this.templateIdentifier,
  });

  static const int maximumTitleLength = 64;
  static const int maximumBodyLength = 240;

  final String title;
  final String body;
  final ReminderNotificationContentCategory category;
  final String sourceIdentifier;
  final String? templateIdentifier;

  bool get isValid =>
      title.trim().isNotEmpty &&
      title.trim().length <= maximumTitleLength &&
      body.trim().isNotEmpty &&
      body.trim().length <= maximumBodyLength;

  ReminderNotificationContent _trimmed() => ReminderNotificationContent(
    title: title.trim(),
    body: body.trim(),
    category: category,
    sourceIdentifier: sourceIdentifier,
    templateIdentifier: templateIdentifier,
  );
}

abstract interface class ReminderNotificationContentProvider {
  Future<ReminderNotificationContent> createContent(
    ReminderNotificationContext context,
  );
}

class RuleBasedReminderNotificationContentProvider
    implements ReminderNotificationContentProvider {
  const RuleBasedReminderNotificationContentProvider();

  static const String sourceIdentifier = 'rule_based_v1';
  static const String fallbackSourceIdentifier = 'rule_based_fallback';
  static const String title = 'A quick Momentum check-in';

  @override
  Future<ReminderNotificationContent> createContent(
    ReminderNotificationContext context,
  ) async => _contentFor(context, source: sourceIdentifier);

  static ReminderNotificationContent fallbackContent(
    ReminderNotificationContext context,
  ) => _contentFor(context, source: fallbackSourceIdentifier);

  static ReminderNotificationContent _contentFor(
    ReminderNotificationContext context, {
    required String source,
  }) {
    final int count = context.pendingTaskCount;
    final String taskCount = '$count ${count == 1 ? 'task' : 'tasks'}';
    final String body = switch (context.windowId) {
      'morning_overview' =>
        'You have $taskCount pending. Let\'s plan a productive day!',
      'afternoon_progress' =>
        count == 1
            ? '1 task is still pending. Pick it and make progress.'
            : '$count tasks are still pending. Pick one and make progress.',
      'evening_progress' =>
        'You have $taskCount remaining. Make one focused push.',
      'day_wrap_up' =>
        count == 1
            ? 'You have 1 task left. Review it and plan tomorrow.'
            : 'You have $count tasks left. Review them and plan tomorrow.',
      _ => 'You have $taskCount pending. Take a moment to make progress.',
    };

    return ReminderNotificationContent(
      title: title,
      body: body,
      category: ReminderNotificationContentCategory.taskCount,
      sourceIdentifier: source,
      templateIdentifier: context.windowId,
    );
  }
}

Future<ReminderNotificationContent> createSafeReminderNotificationContent({
  required ReminderNotificationContentProvider provider,
  required ReminderNotificationContext context,
}) async {
  try {
    final ReminderNotificationContent content = await provider.createContent(
      context,
    );
    if (content.isValid) {
      return content._trimmed();
    }
    developer.log(
      'Reminder content was empty or exceeded its length limit; '
      'using deterministic fallback.',
      name: 'momentum.reminders.content',
    );
  } catch (error) {
    developer.log(
      'Reminder content generation failed (${error.runtimeType}); '
      'using deterministic fallback.',
      name: 'momentum.reminders.content',
    );
  }
  return RuleBasedReminderNotificationContentProvider.fallbackContent(context);
}
