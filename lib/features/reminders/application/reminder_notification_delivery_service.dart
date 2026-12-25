import 'dart:developer' as developer;

import '../data/reminder_notification_service.dart';
import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_check_in_window.dart';
import '../domain/reminder_decision.dart';
import '../domain/reminder_notification_capability.dart';
import '../domain/reminder_repository.dart';
import '../domain/reminder_task_context_summary.dart';
import 'reminder_debug_trace.dart';
import 'reminder_evaluation_coordinator.dart';
import 'reminder_execution_diagnostics.dart';
import 'reminder_notification_content.dart';
import 'reminder_work_attempts.dart';

enum ReminderNotificationDeliveryOutcome {
  noRecord,
  notEligible,
  notDue,
  expired,
  blocked,
  alreadyAttempted,
  acceptedByPlatform,
  outcomeUnknown,
}

class ReminderNotificationDeliveryService {
  ReminderNotificationDeliveryService({
    required ReminderRepository reminderRepository,
    required ReminderEvaluationCoordinator coordinator,
    required ReminderNotificationService notificationService,
    required ReminderEvaluationClock clock,
    ReminderWorkAttemptStore? attemptStore,
    ReminderNotificationContentProvider? contentProvider,
  }) : _reminderRepository = reminderRepository,
       _coordinator = coordinator,
       _notificationService = notificationService,
       _clock = clock,
       _attemptStore = attemptStore,
       _contentProvider =
           contentProvider ??
           const RuleBasedReminderNotificationContentProvider();

  final ReminderRepository _reminderRepository;
  final ReminderEvaluationCoordinator _coordinator;
  final ReminderNotificationService _notificationService;
  final ReminderEvaluationClock _clock;
  final ReminderWorkAttemptStore? _attemptStore;
  final ReminderNotificationContentProvider _contentProvider;

  Future<ReminderNotificationDeliveryOutcome> deliverPersisted({
    required String localDateKey,
    required String windowId,
    ReminderExecutionDiagnosticSession? diagnostics,
  }) async {
    reminderDebugTrace(
      'delivery_service_entry',
      fields: <String, Object?>{
        'localDateKey': localDateKey,
        'windowId': windowId,
      },
    );
    await diagnostics?.record(ReminderExecutionDiagnosticType.deliveryStarted);
    try {
      final ReminderNotificationDeliveryOutcome outcome =
          await _deliverPersisted(
            localDateKey: localDateKey,
            windowId: windowId,
            diagnostics: diagnostics,
          );
      reminderDebugTrace(
        'delivery_service_result',
        fields: <String, Object?>{
          'localDateKey': localDateKey,
          'windowId': windowId,
          'outcome': outcome.name,
        },
      );
      return outcome;
    } catch (error) {
      await diagnostics?.record(
        ReminderExecutionDiagnosticType.deliverySkipped,
        outcomeCode: 'error',
        reasonCode: 'delivery_service_error',
        errorType: error.runtimeType.toString(),
      );
      reminderDebugTrace(
        'delivery_service_failure',
        fields: <String, Object?>{
          'localDateKey': localDateKey,
          'windowId': windowId,
          'errorType': error.runtimeType.toString(),
        },
      );
      rethrow;
    }
  }

  Future<ReminderNotificationDeliveryOutcome> _deliverPersisted({
    required String localDateKey,
    required String windowId,
    ReminderExecutionDiagnosticSession? diagnostics,
  }) async {
    final ReminderCheckInRecord? record = await _reminderRepository
        .getCheckInRecord(localDateKey: localDateKey, windowId: windowId);
    if (record == null) {
      await _recordSkip(
        diagnostics,
        ReminderNotificationDeliveryOutcome.noRecord,
        'no_ledger_record',
      );
      return ReminderNotificationDeliveryOutcome.noRecord;
    }
    if (record.state != ReminderCheckInState.ready ||
        record.decisionCode != ReminderDecisionReason.eligible ||
        record.attemptCount != 0) {
      final String reason = record.attemptCount > 0
          ? 'already_attempted'
          : record.decisionCode == null
          ? 'ledger_not_ready'
          : reminderDecisionReasonCode(record.decisionCode!);
      await _recordSkip(
        diagnostics,
        ReminderNotificationDeliveryOutcome.notEligible,
        reason,
      );
      return ReminderNotificationDeliveryOutcome.notEligible;
    }

    final _DeliveryPreflightResult initialPreflight = await _preflight(
      record,
      includeTaskContext: false,
    );
    final ReminderNotificationDeliveryOutcome? initialOutcome =
        initialPreflight.outcome;
    if (initialOutcome != null) {
      await _setStateForPreflight(record, initialOutcome);
      await _recordSkip(
        diagnostics,
        initialOutcome,
        initialPreflight.reasonCode ?? initialOutcome.name,
      );
      return initialOutcome;
    }

    final ReminderNotificationCapability capability = await _notificationService
        .getCapability();
    if (!capability.canNotify) {
      final _DeliveryPreflightResult blocked = await _recordPreflightFailure(
        record,
        _capabilityErrorCode(capability),
      );
      await _setOpportunityState(
        record,
        ReminderOpportunityState.permanentlySkipped,
      );
      await _recordSkip(
        diagnostics,
        blocked.outcome!,
        blocked.reasonCode ?? 'notification_capability_blocked',
      );
      return blocked.outcome!;
    }

    final _DeliveryPreflightResult finalPreflight = await _preflight(
      record,
      includeTaskContext: true,
    );
    final ReminderNotificationDeliveryOutcome? finalOutcome =
        finalPreflight.outcome;
    if (finalOutcome != null) {
      await _setStateForPreflight(record, finalOutcome);
      await _recordSkip(
        diagnostics,
        finalOutcome,
        finalPreflight.reasonCode ?? finalOutcome.name,
      );
      return finalOutcome;
    }

    await _setOpportunityState(record, ReminderOpportunityState.eligible);
    final int attemptedAtUtcMs = _clock.now().toUtc().millisecondsSinceEpoch;
    final ReminderCheckInRecord? submitting = await _reminderRepository
        .claimDeliveryAttempt(
          localDateKey: record.localDateKey,
          windowId: record.windowId,
          attemptedAtUtcMs: attemptedAtUtcMs,
        );
    if (submitting == null) {
      final int? expiryUtcMs = record.opportunityExpiryUtcMs;
      if (expiryUtcMs != null &&
          _clock.now().toUtc().millisecondsSinceEpoch >= expiryUtcMs) {
        final bool expired = await _reminderRepository.tryMarkExpired(
          localDateKey: record.localDateKey,
          windowId: record.windowId,
        );
        if (expired) {
          await _setOpportunityState(record, ReminderOpportunityState.expired);
          await _recordSkip(
            diagnostics,
            ReminderNotificationDeliveryOutcome.expired,
            'opportunity_expired_before_delivery_claim',
          );
          return ReminderNotificationDeliveryOutcome.expired;
        }
      }
      await _recordSkip(
        diagnostics,
        ReminderNotificationDeliveryOutcome.alreadyAttempted,
        'delivery_claim_denied',
      );
      return ReminderNotificationDeliveryOutcome.alreadyAttempted;
    }

    final int? expiryUtcMs = record.opportunityExpiryUtcMs;
    final int deadlineUtcMs =
        record.catchUpUntilUtcMs != null &&
            expiryUtcMs != null &&
            record.catchUpUntilUtcMs! > expiryUtcMs
        ? record.catchUpUntilUtcMs!
        : expiryUtcMs ?? 0;
    if (expiryUtcMs == null ||
        _clock.now().toUtc().millisecondsSinceEpoch >= deadlineUtcMs) {
      await _reminderRepository.recordAttemptFailure(
        localDateKey: record.localDateKey,
        windowId: record.windowId,
        errorCode: 'opportunity_expired_before_platform',
        outcomeUnknown: false,
      );
      await _setOpportunityState(record, ReminderOpportunityState.expired);
      await _recordSkip(
        diagnostics,
        ReminderNotificationDeliveryOutcome.expired,
        'opportunity_expired_before_platform',
        opportunityExpired: true,
      );
      return ReminderNotificationDeliveryOutcome.expired;
    }

    final ReminderNotificationContent content =
        await createSafeReminderNotificationContent(
          provider: _contentProvider,
          context: ReminderNotificationContext(
            windowId: record.windowId,
            localDateKey: record.localDateKey,
            taskContextSummary: finalPreflight.taskContextSummary!,
            createdAt: _clock.now().toUtc(),
          ),
        );
    await diagnostics?.record(
      ReminderExecutionDiagnosticType.notificationContentSelected,
      outcomeCode: 'selected',
      eligiblePendingTaskCount: finalPreflight.pendingTaskCount,
      contentProviderId: content.sourceIdentifier,
      contentCategory: content.category.name,
    );
    await _setOpportunityState(record, ReminderOpportunityState.submitting);

    try {
      await diagnostics?.record(
        ReminderExecutionDiagnosticType.platformSubmissionStarted,
        eligiblePendingTaskCount: finalPreflight.pendingTaskCount,
        contentProviderId: content.sourceIdentifier,
        contentCategory: content.category.name,
      );
      await _notificationService.showCheckIn(
        id: notificationIdFor(record.localDateKey, record.windowId),
        title: content.title,
        body: content.body,
      );
    } catch (error) {
      await diagnostics?.record(
        ReminderExecutionDiagnosticType.platformFailed,
        outcomeCode: 'unknown',
        reasonCode: 'platform_submission_failed',
        eligiblePendingTaskCount: finalPreflight.pendingTaskCount,
        contentProviderId: content.sourceIdentifier,
        contentCategory: content.category.name,
        errorType: error.runtimeType.toString(),
      );
      await _reminderRepository.recordAttemptFailure(
        localDateKey: record.localDateKey,
        windowId: record.windowId,
        errorCode: 'platform_outcome_unknown',
        outcomeUnknown: true,
      );
      await _setOpportunityState(
        record,
        ReminderOpportunityState.outcomeUnknown,
      );
      developer.log(
        'Reminder platform delivery outcome is unknown '
        '(${error.runtimeType}).',
        name: 'momentum.reminders.delivery',
      );
      return ReminderNotificationDeliveryOutcome.outcomeUnknown;
    }

    await diagnostics?.record(
      ReminderExecutionDiagnosticType.platformAccepted,
      outcomeCode: 'accepted_by_platform',
      eligiblePendingTaskCount: finalPreflight.pendingTaskCount,
      contentProviderId: content.sourceIdentifier,
      contentCategory: content.category.name,
    );
    await _reminderRepository.recordPlatformAcceptance(
      localDateKey: record.localDateKey,
      windowId: record.windowId,
      acceptedAtUtcMs: _clock.now().toUtc().millisecondsSinceEpoch,
    );
    await _setOpportunityState(
      record,
      ReminderOpportunityState.platformAccepted,
    );
    return ReminderNotificationDeliveryOutcome.acceptedByPlatform;
  }

  Future<void> _setStateForPreflight(
    ReminderCheckInRecord record,
    ReminderNotificationDeliveryOutcome outcome,
  ) async {
    switch (outcome) {
      case ReminderNotificationDeliveryOutcome.expired:
        await _setOpportunityState(record, ReminderOpportunityState.expired);
      case ReminderNotificationDeliveryOutcome.blocked:
      case ReminderNotificationDeliveryOutcome.notEligible:
        await _setOpportunityState(
          record,
          ReminderOpportunityState.permanentlySkipped,
        );
      case ReminderNotificationDeliveryOutcome.noRecord:
      case ReminderNotificationDeliveryOutcome.notDue:
      case ReminderNotificationDeliveryOutcome.alreadyAttempted:
      case ReminderNotificationDeliveryOutcome.acceptedByPlatform:
      case ReminderNotificationDeliveryOutcome.outcomeUnknown:
        break;
    }
  }

  Future<void> _setOpportunityState(
    ReminderCheckInRecord record,
    ReminderOpportunityState state,
  ) async {
    final ReminderWorkAttemptStore? attemptStore = _attemptStore;
    final int? expiryUtcMs = record.opportunityExpiryUtcMs;
    if (attemptStore == null || expiryUtcMs == null) return;
    final ReminderOpportunityState? currentState = await attemptStore
        .getOpportunityState(
          localDateKey: record.localDateKey,
          windowId: record.windowId,
        );
    if (currentState == null) return;
    await attemptStore.setOpportunityState(
      target: ReminderWorkAttemptTarget(
        localDateKey: record.localDateKey,
        windowId: record.windowId,
        scheduledStartUtcMs:
            expiryUtcMs -
            ReminderEvaluationCoordinator.gracePeriod.inMilliseconds,
        originalExpiryUtcMs: expiryUtcMs,
        catchUpUntilUtcMs: record.catchUpUntilUtcMs,
      ),
      state: state,
      nowUtcMs: _clock.now().toUtc().millisecondsSinceEpoch,
    );
  }

  static int notificationIdFor(String localDateKey, String windowId) {
    final int windowIndex = ReminderCheckInWindow.defaults.indexWhere(
      (ReminderCheckInWindow window) => window.id == windowId,
    );
    if (windowIndex < 0) {
      throw ArgumentError.value(
        windowId,
        'windowId',
        'Unknown check-in window.',
      );
    }
    final int civilDate = int.parse(localDateKey.replaceAll('-', ''));
    return civilDate * ReminderCheckInWindow.defaults.length + windowIndex;
  }

  Future<_DeliveryPreflightResult> _preflight(
    ReminderCheckInRecord record, {
    required bool includeTaskContext,
  }) async {
    final ReminderDeliveryValidation validation = await _coordinator
        .revalidateForDelivery(record, includeTaskContext: includeTaskContext);
    switch (validation.eligibility) {
      case ReminderDeliveryEligibility.notDue:
        return const _DeliveryPreflightResult.stopped(
          ReminderNotificationDeliveryOutcome.notDue,
          'not_due',
        );
      case ReminderDeliveryEligibility.expired:
        final bool expired = await _reminderRepository.tryMarkExpired(
          localDateKey: record.localDateKey,
          windowId: record.windowId,
        );
        return _DeliveryPreflightResult.stopped(
          expired
              ? ReminderNotificationDeliveryOutcome.expired
              : ReminderNotificationDeliveryOutcome.alreadyAttempted,
          expired ? 'opportunity_expired' : 'already_attempted',
        );
      case ReminderDeliveryEligibility.eligible:
        final ReminderTaskContextSummary? taskContextSummary =
            validation.taskContextSummary;
        final int? pendingTaskCount = validation.pendingTaskCount;
        if (pendingTaskCount == null || pendingTaskCount <= 0) {
          return _recordPreflightFailure(record, 'no_pending_tasks');
        }
        if (includeTaskContext && taskContextSummary == null) {
          return _recordPreflightFailure(record, 'task_context_unavailable');
        }
        return _DeliveryPreflightResult.eligible(
          pendingTaskCount: pendingTaskCount,
          taskContextSummary: taskContextSummary,
        );
      case ReminderDeliveryEligibility.opportunityExpiryUnavailable:
        return _recordPreflightFailure(
          record,
          'opportunity_expiry_unavailable',
        );
      case ReminderDeliveryEligibility.remindersDisabled:
        return _recordPreflightFailure(record, 'reminders_disabled');
      case ReminderDeliveryEligibility.windowDisabled:
        return _recordPreflightFailure(record, 'window_disabled');
      case ReminderDeliveryEligibility.staleOpportunity:
        return _recordPreflightFailure(record, 'stale_opportunity');
      case ReminderDeliveryEligibility.quietHours:
        return _recordPreflightFailure(record, 'quiet_hours');
      case ReminderDeliveryEligibility.noPendingTasks:
        return _recordPreflightFailure(record, 'no_pending_tasks');
    }
  }

  Future<void> _recordSkip(
    ReminderExecutionDiagnosticSession? diagnostics,
    ReminderNotificationDeliveryOutcome outcome,
    String reasonCode, {
    bool? opportunityExpired,
  }) async {
    await diagnostics?.record(
      ReminderExecutionDiagnosticType.deliverySkipped,
      outcomeCode: outcome.name,
      reasonCode: reasonCode,
      opportunityExpired: opportunityExpired,
    );
  }

  Future<_DeliveryPreflightResult> _recordPreflightFailure(
    ReminderCheckInRecord record,
    String errorCode,
  ) async {
    final bool recorded = await _reminderRepository
        .recordDeliveryPreflightFailure(
          localDateKey: record.localDateKey,
          windowId: record.windowId,
          errorCode: errorCode,
        );
    return _DeliveryPreflightResult.stopped(
      recorded
          ? ReminderNotificationDeliveryOutcome.blocked
          : ReminderNotificationDeliveryOutcome.alreadyAttempted,
      errorCode,
    );
  }

  String _capabilityErrorCode(ReminderNotificationCapability capability) {
    if (!capability.isSupported) {
      return 'notifications_unsupported';
    }
    if (capability.permission == ReminderNotificationPermission.denied) {
      return 'permission_denied';
    }
    if (capability.permission == ReminderNotificationPermission.unknown) {
      return 'permission_unverified';
    }
    if (capability.appNotifications ==
        ReminderNotificationAvailability.disabled) {
      return 'app_notifications_disabled';
    }
    if (capability.appNotifications ==
        ReminderNotificationAvailability.unknown) {
      return 'app_notifications_unverified';
    }
    if (capability.checkInChannel ==
        ReminderNotificationAvailability.disabled) {
      return 'check_in_channel_disabled';
    }
    return 'check_in_channel_unverified';
  }
}

class _DeliveryPreflightResult {
  const _DeliveryPreflightResult.eligible({
    required this.pendingTaskCount,
    required this.taskContextSummary,
  }) : outcome = null,
       reasonCode = null;

  const _DeliveryPreflightResult.stopped(this.outcome, this.reasonCode)
    : pendingTaskCount = null,
      taskContextSummary = null;

  final ReminderTaskContextSummary? taskContextSummary;
  final int? pendingTaskCount;
  final ReminderNotificationDeliveryOutcome? outcome;
  final String? reasonCode;
}
