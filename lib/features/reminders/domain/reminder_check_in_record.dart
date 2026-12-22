import 'reminder_check_in_window.dart';
import 'reminder_decision.dart';

enum ReminderCheckInState {
  suppressed('suppressed'),
  ready('ready'),
  submitting('submitting'),
  acceptedByPlatform('accepted_by_platform'),
  failed('failed'),
  unknown('unknown'),
  expired('expired');

  const ReminderCheckInState(this.code);

  final String code;

  static ReminderCheckInState fromCode(String code) {
    for (final ReminderCheckInState state in values) {
      if (state.code == code) return state;
    }
    throw FormatException('Unknown reminder check-in state: $code');
  }
}

class ReminderCheckInRecord {
  ReminderCheckInRecord({
    required this.localDateKey,
    required this.windowId,
    required this.windowMinuteOfDay,
    required this.evaluatedAtUtcMs,
    this.opportunityExpiryUtcMs,
    this.catchUpUntilUtcMs,
    required this.decisionCode,
    required this.state,
    required this.attemptCount,
    required this.lastAttemptAtUtcMs,
    required this.platformAcceptedAtUtcMs,
    required this.lastErrorCode,
  }) {
    if (!_isCanonicalDateKey(localDateKey)) {
      throw ArgumentError.value(
        localDateKey,
        'localDateKey',
        'Must be a valid YYYY-MM-DD civil date.',
      );
    }
    if (!ReminderCheckInWindow.defaults.any(
      (ReminderCheckInWindow window) => window.id == windowId,
    )) {
      throw ArgumentError.value(
        windowId,
        'windowId',
        'Unknown check-in window.',
      );
    }
    if (windowMinuteOfDay < 0 || windowMinuteOfDay >= 24 * 60) {
      throw RangeError.range(windowMinuteOfDay, 0, 1439, 'windowMinuteOfDay');
    }
    final int? expiryUtcMs = opportunityExpiryUtcMs;
    final int? catchUpUntilUtcMs = this.catchUpUntilUtcMs;
    if (catchUpUntilUtcMs != null && expiryUtcMs == null) {
      throw ArgumentError.value(
        catchUpUntilUtcMs,
        'catchUpUntilUtcMs',
        'Requires the immutable original opportunity expiry.',
      );
    }
    if (catchUpUntilUtcMs != null) {
      final int scheduledStartUtcMs =
          expiryUtcMs! - const Duration(minutes: 15).inMilliseconds;
      if (catchUpUntilUtcMs < scheduledStartUtcMs ||
          catchUpUntilUtcMs - scheduledStartUtcMs >
              const Duration(hours: 6).inMilliseconds) {
        throw ArgumentError.value(
          catchUpUntilUtcMs,
          'catchUpUntilUtcMs',
          'Must be within six hours of the scheduled start.',
        );
      }
    }
    final int effectiveExpiryUtcMs =
        catchUpUntilUtcMs != null && catchUpUntilUtcMs > expiryUtcMs!
        ? catchUpUntilUtcMs
        : expiryUtcMs ?? evaluatedAtUtcMs;
    if (expiryUtcMs != null && effectiveExpiryUtcMs <= evaluatedAtUtcMs) {
      throw ArgumentError.value(
        effectiveExpiryUtcMs,
        'opportunityExpiryUtcMs',
        'The delivery deadline must be after the evaluation instant.',
      );
    }
    if (attemptCount < 0) {
      throw RangeError.value(attemptCount, 'attemptCount');
    }
    _validateState();
  }

  final String localDateKey;
  final String windowId;
  final int windowMinuteOfDay;
  final int evaluatedAtUtcMs;
  final int? opportunityExpiryUtcMs;
  final int? catchUpUntilUtcMs;
  final ReminderDecisionReason? decisionCode;
  final ReminderCheckInState state;
  final int attemptCount;
  final int? lastAttemptAtUtcMs;
  final int? platformAcceptedAtUtcMs;
  final String? lastErrorCode;

  static ReminderCheckInRecord claim({
    required String localDateKey,
    required String windowId,
    required int windowMinuteOfDay,
    required int evaluatedAtUtcMs,
    int? opportunityExpiryUtcMs,
    int? catchUpUntilUtcMs,
  }) {
    return ReminderCheckInRecord(
      localDateKey: localDateKey,
      windowId: windowId,
      windowMinuteOfDay: windowMinuteOfDay,
      evaluatedAtUtcMs: evaluatedAtUtcMs,
      opportunityExpiryUtcMs: opportunityExpiryUtcMs,
      catchUpUntilUtcMs: catchUpUntilUtcMs,
      decisionCode: null,
      state: ReminderCheckInState.ready,
      attemptCount: 0,
      lastAttemptAtUtcMs: null,
      platformAcceptedAtUtcMs: null,
      lastErrorCode: null,
    );
  }

  static bool _isCanonicalDateKey(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    final List<int> parts = value.split('-').map(int.parse).toList();
    final DateTime date = DateTime.utc(parts[0], parts[1], parts[2]);
    return date.year == parts[0] &&
        date.month == parts[1] &&
        date.day == parts[2];
  }

  void _validateState() {
    if (state == ReminderCheckInState.acceptedByPlatform) {
      if (decisionCode != ReminderDecisionReason.eligible ||
          attemptCount == 0 ||
          lastAttemptAtUtcMs == null ||
          platformAcceptedAtUtcMs == null) {
        throw ArgumentError(
          'Platform acceptance requires an eligible decision, a recorded '
          'attempt, and an acceptance timestamp.',
        );
      }
    } else if (platformAcceptedAtUtcMs != null) {
      throw ArgumentError(
        'Only accepted_by_platform records may have an acceptance timestamp.',
      );
    }

    if (state == ReminderCheckInState.suppressed) {
      if (decisionCode == null ||
          decisionCode == ReminderDecisionReason.eligible) {
        throw ArgumentError(
          'Suppressed records require a non-eligible decision.',
        );
      }
    } else if (state == ReminderCheckInState.submitting ||
        state == ReminderCheckInState.failed ||
        state == ReminderCheckInState.unknown) {
      if (decisionCode != ReminderDecisionReason.eligible) {
        throw ArgumentError(
          'Platform-operation states require an eligible decision.',
        );
      }
    } else if (state == ReminderCheckInState.ready &&
        decisionCode != null &&
        decisionCode != ReminderDecisionReason.eligible) {
      throw ArgumentError('A ready record must be undecided or eligible.');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReminderCheckInRecord &&
          localDateKey == other.localDateKey &&
          windowId == other.windowId &&
          windowMinuteOfDay == other.windowMinuteOfDay &&
          evaluatedAtUtcMs == other.evaluatedAtUtcMs &&
          opportunityExpiryUtcMs == other.opportunityExpiryUtcMs &&
          catchUpUntilUtcMs == other.catchUpUntilUtcMs &&
          decisionCode == other.decisionCode &&
          state == other.state &&
          attemptCount == other.attemptCount &&
          lastAttemptAtUtcMs == other.lastAttemptAtUtcMs &&
          platformAcceptedAtUtcMs == other.platformAcceptedAtUtcMs &&
          lastErrorCode == other.lastErrorCode;

  @override
  int get hashCode => Object.hash(
    localDateKey,
    windowId,
    windowMinuteOfDay,
    evaluatedAtUtcMs,
    opportunityExpiryUtcMs,
    catchUpUntilUtcMs,
    decisionCode,
    state,
    attemptCount,
    lastAttemptAtUtcMs,
    platformAcceptedAtUtcMs,
    lastErrorCode,
  );
}

class ReminderClaimResult {
  const ReminderClaimResult({required this.claimed, required this.record});

  final bool claimed;
  final ReminderCheckInRecord record;
}

enum ReminderDecisionPersistenceOutcome {
  claimed,
  recoveredProvisional,
  duplicate,
}

class ReminderDecisionPersistenceResult {
  const ReminderDecisionPersistenceResult({
    required this.outcome,
    required this.record,
  });

  final ReminderDecisionPersistenceOutcome outcome;
  final ReminderCheckInRecord record;
}

ReminderDecisionReason? reminderDecisionReasonFromCode(String? code) {
  if (code == null) return null;
  for (final ReminderDecisionReason reason in ReminderDecisionReason.values) {
    if (reason.code == code) return reason;
  }
  throw FormatException('Unknown reminder decision code: $code');
}
