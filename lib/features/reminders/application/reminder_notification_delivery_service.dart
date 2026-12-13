import 'dart:developer' as developer;

import '../data/reminder_notification_service.dart';
import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_check_in_window.dart';
import '../domain/reminder_decision.dart';
import '../domain/reminder_notification_capability.dart';
import '../domain/reminder_repository.dart';
import 'reminder_debug_trace.dart';
import 'reminder_evaluation_coordinator.dart';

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
  }) : _reminderRepository = reminderRepository,
       _coordinator = coordinator,
       _notificationService = notificationService,
       _clock = clock;

  static const String notificationTitle = 'A quick Momentum check-in';
  static const String notificationBody = 'Take a moment to review your day.';

  final ReminderRepository _reminderRepository;
  final ReminderEvaluationCoordinator _coordinator;
  final ReminderNotificationService _notificationService;
  final ReminderEvaluationClock _clock;

  Future<ReminderNotificationDeliveryOutcome> deliverPersisted({
    required String localDateKey,
    required String windowId,
  }) async {
    reminderDebugTrace(
      'delivery_service_entry',
      fields: <String, Object?>{
        'localDateKey': localDateKey,
        'windowId': windowId,
      },
    );
    try {
      final ReminderNotificationDeliveryOutcome outcome =
          await _deliverPersisted(
            localDateKey: localDateKey,
            windowId: windowId,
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
  }) async {
    final ReminderCheckInRecord? record = await _reminderRepository
        .getCheckInRecord(localDateKey: localDateKey, windowId: windowId);
    if (record == null) {
      return ReminderNotificationDeliveryOutcome.noRecord;
    }
    if (record.state != ReminderCheckInState.ready ||
        record.decisionCode != ReminderDecisionReason.eligible ||
        record.attemptCount != 0) {
      return ReminderNotificationDeliveryOutcome.notEligible;
    }

    final ReminderNotificationDeliveryOutcome? initialPreflight =
        await _preflightOutcome(record);
    if (initialPreflight != null) {
      return initialPreflight;
    }

    final ReminderNotificationCapability capability = await _notificationService
        .getCapability();
    if (!capability.canNotify) {
      return _recordPreflightFailure(record, _capabilityErrorCode(capability));
    }

    final ReminderNotificationDeliveryOutcome? finalPreflight =
        await _preflightOutcome(record);
    if (finalPreflight != null) {
      return finalPreflight;
    }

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
          return ReminderNotificationDeliveryOutcome.expired;
        }
      }
      return ReminderNotificationDeliveryOutcome.alreadyAttempted;
    }

    final int? expiryUtcMs = record.opportunityExpiryUtcMs;
    if (expiryUtcMs == null ||
        _clock.now().toUtc().millisecondsSinceEpoch >= expiryUtcMs) {
      await _reminderRepository.recordAttemptFailure(
        localDateKey: record.localDateKey,
        windowId: record.windowId,
        errorCode: 'opportunity_expired_before_platform',
        outcomeUnknown: false,
      );
      return ReminderNotificationDeliveryOutcome.expired;
    }

    try {
      await _notificationService.showCheckIn(
        id: notificationIdFor(record.localDateKey, record.windowId),
        title: notificationTitle,
        body: notificationBody,
      );
    } catch (error, stackTrace) {
      await _reminderRepository.recordAttemptFailure(
        localDateKey: record.localDateKey,
        windowId: record.windowId,
        errorCode: 'platform_outcome_unknown',
        outcomeUnknown: true,
      );
      developer.log(
        'Reminder platform delivery outcome is unknown.',
        name: 'momentum.reminders.delivery',
        error: error,
        stackTrace: stackTrace,
      );
      return ReminderNotificationDeliveryOutcome.outcomeUnknown;
    }

    await _reminderRepository.recordPlatformAcceptance(
      localDateKey: record.localDateKey,
      windowId: record.windowId,
      acceptedAtUtcMs: _clock.now().toUtc().millisecondsSinceEpoch,
    );
    return ReminderNotificationDeliveryOutcome.acceptedByPlatform;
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

  Future<ReminderNotificationDeliveryOutcome?> _preflightOutcome(
    ReminderCheckInRecord record,
  ) async {
    final ReminderDeliveryEligibility eligibility = await _coordinator
        .revalidateForDelivery(record);
    switch (eligibility) {
      case ReminderDeliveryEligibility.notDue:
        return ReminderNotificationDeliveryOutcome.notDue;
      case ReminderDeliveryEligibility.expired:
        final bool expired = await _reminderRepository.tryMarkExpired(
          localDateKey: record.localDateKey,
          windowId: record.windowId,
        );
        return expired
            ? ReminderNotificationDeliveryOutcome.expired
            : ReminderNotificationDeliveryOutcome.alreadyAttempted;
      case ReminderDeliveryEligibility.eligible:
        return null;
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

  Future<ReminderNotificationDeliveryOutcome> _recordPreflightFailure(
    ReminderCheckInRecord record,
    String errorCode,
  ) async {
    final bool recorded = await _reminderRepository
        .recordDeliveryPreflightFailure(
          localDateKey: record.localDateKey,
          windowId: record.windowId,
          errorCode: errorCode,
        );
    return recorded
        ? ReminderNotificationDeliveryOutcome.blocked
        : ReminderNotificationDeliveryOutcome.alreadyAttempted;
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
