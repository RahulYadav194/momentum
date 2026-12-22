import 'dart:developer' as developer;

import 'package:uuid/uuid.dart';

import '../domain/reminder_decision.dart';

String reminderDecisionReasonCode(ReminderDecisionReason reason) =>
    switch (reason) {
      ReminderDecisionReason.eligible => 'eligible',
      ReminderDecisionReason.noPendingTasks => 'no_pending_tasks',
      ReminderDecisionReason.windowDisabled => 'window_disabled',
      ReminderDecisionReason.alreadyNotified => 'already_notified',
      ReminderDecisionReason.quietHours => 'quiet_hours',
    };

enum ReminderExecutionDiagnosticType {
  workScheduled,
  workScheduleFailed,
  workCancelled,
  workerEntered,
  dependenciesReady,
  targetValidated,
  attemptReservationStarted,
  attemptReservationCompleted,
  eligibilityEvaluationStarted,
  eligibilityEvaluationCompleted,
  deliveryStarted,
  deliverySkipped,
  notificationContentSelected,
  platformSubmissionStarted,
  platformAccepted,
  platformFailed,
  workerCompleted,
}

class ReminderExecutionDiagnosticEvent {
  ReminderExecutionDiagnosticEvent({
    String? eventId,
    required this.type,
    required this.opportunityKey,
    required DateTime occurredAtUtc,
    this.executionId,
    this.localDateKey,
    this.windowId,
    this.scheduledStartUtcMs,
    this.originalExpiryUtcMs,
    this.catchUpUntilUtcMs,
    this.evaluationAtUtcMs,
    this.outcomeCode,
    this.reasonCode,
    this.opportunityExpired,
    this.attemptReservationStatus,
    this.attemptCount,
    this.eligiblePendingTaskCount,
    this.contentProviderId,
    this.contentCategory,
    this.durationMs,
    this.errorType,
  }) : eventId = eventId ?? const Uuid().v4(),
       occurredAtUtc = occurredAtUtc.toUtc();

  final String eventId;
  final String? executionId;
  final String opportunityKey;
  final ReminderExecutionDiagnosticType type;
  final DateTime occurredAtUtc;
  final String? localDateKey;
  final String? windowId;
  final int? scheduledStartUtcMs;
  final int? originalExpiryUtcMs;
  final int? catchUpUntilUtcMs;
  final int? evaluationAtUtcMs;
  final String? outcomeCode;
  final String? reasonCode;
  final bool? opportunityExpired;
  final String? attemptReservationStatus;
  final int? attemptCount;
  final int? eligiblePendingTaskCount;
  final String? contentProviderId;
  final String? contentCategory;
  final int? durationMs;
  final String? errorType;

  Map<String, Object?> toJson() => <String, Object?>{
    'eventId': eventId,
    'executionId': executionId,
    'opportunityKey': opportunityKey,
    'eventType': type.name,
    'occurredAtUtc': occurredAtUtc.toIso8601String(),
    'localDateKey': localDateKey,
    'windowId': windowId,
    'scheduledStartUtcMs': scheduledStartUtcMs,
    'originalExpiryUtcMs': originalExpiryUtcMs,
    'catchUpUntilUtcMs': catchUpUntilUtcMs,
    'evaluationAtUtcMs': evaluationAtUtcMs,
    'outcomeCode': outcomeCode,
    'reasonCode': reasonCode,
    'opportunityExpired': opportunityExpired,
    'attemptReservationStatus': attemptReservationStatus,
    'attemptCount': attemptCount,
    'eligiblePendingTaskCount': eligiblePendingTaskCount,
    'contentProviderId': contentProviderId,
    'contentCategory': contentCategory,
    'durationMs': durationMs,
    'errorType': errorType,
  };
}

abstract interface class ReminderExecutionDiagnosticStore {
  Future<void> record(ReminderExecutionDiagnosticEvent event);

  Future<List<ReminderExecutionDiagnosticEvent>> getForOpportunity({
    required String localDateKey,
    required String windowId,
    int limit = 100,
  });
}

class ReminderExecutionDiagnosticConnection {
  const ReminderExecutionDiagnosticConnection({
    required this.store,
    required this.close,
  });

  final ReminderExecutionDiagnosticStore store;
  final Future<void> Function() close;
}

class NoOpReminderExecutionDiagnosticStore
    implements ReminderExecutionDiagnosticStore {
  const NoOpReminderExecutionDiagnosticStore();

  @override
  Future<void> record(ReminderExecutionDiagnosticEvent event) async {}

  @override
  Future<List<ReminderExecutionDiagnosticEvent>> getForOpportunity({
    required String localDateKey,
    required String windowId,
    int limit = 100,
  }) async => <ReminderExecutionDiagnosticEvent>[];
}

class ReminderExecutionDiagnosticSession {
  ReminderExecutionDiagnosticSession({
    required ReminderExecutionDiagnosticStore store,
    required this.executionId,
    required this.localDateKey,
    required this.windowId,
    required this.scheduledStartUtcMs,
    required this.originalExpiryUtcMs,
    this.catchUpUntilUtcMs,
    DateTime Function()? nowUtc,
    String Function()? eventIdFactory,
  }) : _store = store,
       _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _eventIdFactory = eventIdFactory ?? const Uuid().v4;

  final ReminderExecutionDiagnosticStore _store;
  final String executionId;
  final String localDateKey;
  final String windowId;
  final int scheduledStartUtcMs;
  final int originalExpiryUtcMs;
  final int? catchUpUntilUtcMs;
  final DateTime Function() _nowUtc;
  final String Function() _eventIdFactory;

  String get opportunityKey => 'momentum.reminder.$localDateKey.$windowId';

  Future<void> record(
    ReminderExecutionDiagnosticType type, {
    DateTime? occurredAtUtc,
    int? evaluationAtUtcMs,
    String? outcomeCode,
    String? reasonCode,
    bool? opportunityExpired,
    String? attemptReservationStatus,
    int? attemptCount,
    int? eligiblePendingTaskCount,
    String? contentProviderId,
    String? contentCategory,
    int? durationMs,
    String? errorType,
  }) async {
    if (_store is NoOpReminderExecutionDiagnosticStore) return;
    final ReminderExecutionDiagnosticEvent event =
        ReminderExecutionDiagnosticEvent(
          eventId: _eventIdFactory(),
          executionId: executionId,
          opportunityKey: opportunityKey,
          type: type,
          occurredAtUtc: occurredAtUtc ?? _nowUtc(),
          localDateKey: localDateKey,
          windowId: windowId,
          scheduledStartUtcMs: scheduledStartUtcMs,
          originalExpiryUtcMs: originalExpiryUtcMs,
          catchUpUntilUtcMs: catchUpUntilUtcMs,
          evaluationAtUtcMs: evaluationAtUtcMs,
          outcomeCode: outcomeCode,
          reasonCode: reasonCode,
          opportunityExpired: opportunityExpired,
          attemptReservationStatus: attemptReservationStatus,
          attemptCount: attemptCount,
          eligiblePendingTaskCount: eligiblePendingTaskCount,
          contentProviderId: contentProviderId,
          contentCategory: contentCategory,
          durationMs: durationMs,
          errorType: errorType,
        );
    await recordReminderExecutionDiagnosticSafely(_store, event);
  }

  Future<void> recordForOpportunity({
    required String windowId,
    required int scheduledStartUtcMs,
    required int originalExpiryUtcMs,
    int? catchUpUntilUtcMs,
    required ReminderExecutionDiagnosticType type,
    String? outcomeCode,
    String? reasonCode,
  }) async {
    if (_store is NoOpReminderExecutionDiagnosticStore) return;
    await recordReminderExecutionDiagnosticSafely(
      _store,
      ReminderExecutionDiagnosticEvent(
        eventId: _eventIdFactory(),
        executionId: executionId,
        opportunityKey: 'momentum.reminder.$localDateKey.$windowId',
        type: type,
        occurredAtUtc: _nowUtc(),
        localDateKey: localDateKey,
        windowId: windowId,
        scheduledStartUtcMs: scheduledStartUtcMs,
        originalExpiryUtcMs: originalExpiryUtcMs,
        catchUpUntilUtcMs: catchUpUntilUtcMs,
        outcomeCode: outcomeCode,
        reasonCode: reasonCode,
      ),
    );
  }
}

Future<void> recordReminderExecutionDiagnosticSafely(
  ReminderExecutionDiagnosticStore store,
  ReminderExecutionDiagnosticEvent event,
) async {
  try {
    await store.record(event);
  } catch (error) {
    developer.log(
      'Reminder diagnostic persistence failed '
      'for ${event.type.name} (${error.runtimeType}).',
      name: 'momentum.reminders.diagnostics',
    );
  }
}
