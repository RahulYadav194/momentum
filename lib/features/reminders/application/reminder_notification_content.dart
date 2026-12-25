import 'dart:developer' as developer;

import '../domain/reminder_task_context_summary.dart';

enum ReminderNotificationContentCategory {
  taskCount,
  taskSpecific,
  encouragement,
}

class ReminderNotificationContext {
  const ReminderNotificationContext({
    required this.windowId,
    required this.localDateKey,
    required this.taskContextSummary,
    required this.createdAt,
  });

  final String windowId;
  final String localDateKey;
  final ReminderTaskContextSummary taskContextSummary;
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

  static const String sourceIdentifier = 'rule_based_v2';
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
    final ReminderTaskContextSummary summary = context.taskContextSummary;
    final int eligibleCount = summary.eligiblePendingTaskCount;
    final String eligibleCountText = _count(
      eligibleCount,
      singular: 'eligible pending task',
      plural: 'eligible pending tasks',
    );
    final String body = switch (context.windowId) {
      'morning_overview' when summary.plannedTodayTaskCount > 0 =>
        '${_count(summary.plannedTodayTaskCount, singular: 'task', plural: 'tasks')} '
            'planned for today. Choose a first focus.',
      'morning_overview' =>
        'Nothing is planned for today. Choose a first focus from your '
            '$eligibleCountText.',
      'afternoon_progress' when (summary.completedTodayTaskCount ?? 0) > 0 =>
        'You completed ${_count(summary.completedTodayTaskCount!, singular: 'task', plural: 'tasks')} '
            'today. $eligibleCountText ${eligibleCount == 1 ? 'remains' : 'remain'}.',
      'afternoon_progress' =>
        'A quick progress check: $eligibleCountText '
            '${eligibleCount == 1 ? 'remains' : 'remain'}. Choose one next step.',
      'evening_progress' when summary.overduePendingTaskCount > 0 =>
        '${_count(summary.overduePendingTaskCount, singular: 'pending task is', plural: 'pending tasks are')} '
            'past ${summary.overduePendingTaskCount == 1 ? 'its' : 'their'} due date. '
            'Choose one manageable next step.',
      'evening_progress' =>
        'You have $eligibleCountText to choose from. Take one manageable next step.',
      'day_wrap_up' when eligibleCount == 1 =>
        'Review your 1 eligible pending task and plan what to pick up tomorrow.',
      'day_wrap_up' =>
        'Review your $eligibleCountText and plan what to pick up tomorrow.',
      _ => 'You have $eligibleCountText. Take a moment to make progress.',
    };

    return ReminderNotificationContent(
      title: title,
      body: body,
      category: ReminderNotificationContentCategory.taskCount,
      sourceIdentifier: source,
      templateIdentifier: context.windowId,
    );
  }

  static String _count(
    int count, {
    required String singular,
    required String plural,
  }) => '$count ${count == 1 ? singular : plural}';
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
