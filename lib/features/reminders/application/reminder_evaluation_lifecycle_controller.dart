import 'dart:async';

import 'reminder_evaluation_coordinator.dart';
import 'reminder_evaluation_result.dart';

abstract interface class ReminderScheduledTask {
  void cancel();
}

abstract interface class ReminderEvaluationScheduler {
  ReminderScheduledTask schedule(Duration delay, void Function() callback);
}

class TimerReminderEvaluationScheduler implements ReminderEvaluationScheduler {
  const TimerReminderEvaluationScheduler();

  @override
  ReminderScheduledTask schedule(Duration delay, void Function() callback) =>
      _TimerReminderScheduledTask(Timer(delay, callback));
}

class _TimerReminderScheduledTask implements ReminderScheduledTask {
  _TimerReminderScheduledTask(this._timer);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}

class ReminderEvaluationLifecycleController {
  ReminderEvaluationLifecycleController({
    required Future<ReminderEvaluationResult> Function() evaluatePass,
    required Future<DateTime?> Function() nextWindowStart,
    required ReminderEvaluationClock clock,
    required ReminderEvaluationScheduler scheduler,
    required this.onResult,
    required this.onError,
  }) : _evaluatePass = evaluatePass,
       _nextWindowStart = nextWindowStart,
       _clock = clock,
       _scheduler = scheduler;

  static const Duration retryDelay = Duration(seconds: 30);
  static const int maxRetriesPerWindow = 2;

  final Future<ReminderEvaluationResult> Function() _evaluatePass;
  final Future<DateTime?> Function() _nextWindowStart;
  final ReminderEvaluationClock _clock;
  final ReminderEvaluationScheduler _scheduler;
  final void Function(ReminderEvaluationResult result) onResult;
  final void Function(Object error, StackTrace stackTrace) onError;

  ReminderScheduledTask? _scheduledTask;
  bool _started = false;
  bool _foreground = false;
  bool _running = false;
  bool _queued = false;
  bool _disposed = false;
  int _retryCount = 0;

  Future<void> start() {
    if (_disposed || _started) return Future<void>.value();
    _started = true;
    _foreground = true;
    return _runEvaluation();
  }

  Future<void> resume() {
    if (_disposed) return Future<void>.value();
    if (_foreground) return Future<void>.value();
    _foreground = true;
    _cancelScheduledTask();
    _retryCount = 0;
    if (_running) {
      _queued = true;
      return Future<void>.value();
    }
    return _runEvaluation();
  }

  Future<void> reevaluate() {
    if (_disposed) return Future<void>.value();
    if (!_started) return start();
    if (!_foreground) return Future<void>.value();

    _cancelScheduledTask();
    _retryCount = 0;
    if (_running) {
      _queued = true;
      return Future<void>.value();
    }
    return _runEvaluation();
  }

  void pause() {
    _foreground = false;
    _queued = false;
    _cancelScheduledTask();
  }

  void dispose() {
    _disposed = true;
    _foreground = false;
    _queued = false;
    _cancelScheduledTask();
  }

  Future<void> _runEvaluation() async {
    if (_disposed || !_foreground) return;
    if (_running) {
      _queued = true;
      return;
    }

    _running = true;
    try {
      do {
        _queued = false;
        ReminderEvaluationResult? result;
        try {
          result = await _evaluatePass();
          onResult(result);
        } catch (error, stackTrace) {
          onError(error, stackTrace);
        }

        if (_disposed || !_foreground) break;
        if (_queued) continue;

        final DateTime nowUtc = _clock.now().toUtc();
        final List<DateTime> activeRetryDeadlines =
            result?.items
                .where(
                  (item) =>
                      item.outcome == ReminderEvaluationOutcome.error &&
                      item.safeToRetry &&
                      item.retryUntilUtc != null &&
                      nowUtc.isBefore(item.retryUntilUtc!.toUtc()),
                )
                .map((item) => item.retryUntilUtc!.toUtc())
                .toList() ??
            <DateTime>[];
        if (activeRetryDeadlines.isNotEmpty &&
            _retryCount < maxRetriesPerWindow) {
          _retryCount++;
          activeRetryDeadlines.sort();
          final Duration untilGraceExpiry =
              activeRetryDeadlines.last.difference(nowUtc) -
              const Duration(milliseconds: 1);
          _schedule(
            untilGraceExpiry < retryDelay ? untilGraceExpiry : retryDelay,
            retryDeadlineUtc: activeRetryDeadlines.last,
          );
          break;
        }

        _retryCount = 0;
        await _scheduleNextWindow();
        break;
      } while (_queued);
    } finally {
      _running = false;
      if (_queued && !_disposed && _foreground) {
        _queued = false;
        unawaited(_runEvaluation());
      }
    }
  }

  Future<void> _scheduleNextWindow() async {
    try {
      final DateTime? nextWindow = await _nextWindowStart();
      if (nextWindow == null) {
        _retryCount = 0;
        return;
      }
      final DateTime nextWindowUtc = nextWindow.toUtc();
      final Duration delay = nextWindowUtc.difference(_clock.now().toUtc());
      _retryCount = 0;
      _schedule(delay.isNegative ? Duration.zero : delay);
    } catch (error, stackTrace) {
      onError(error, stackTrace);
      if (_retryCount < maxRetriesPerWindow) {
        _retryCount++;
        _scheduleNextWindowRetry(retryDelay);
      }
    }
  }

  void _scheduleNextWindowRetry(Duration delay) {
    if (_disposed || !_foreground) return;
    _cancelScheduledTask();
    _scheduledTask = _scheduler.schedule(delay, () {
      _scheduledTask = null;
      unawaited(_scheduleNextWindow());
    });
  }

  void _schedule(Duration delay, {DateTime? retryDeadlineUtc}) {
    if (_disposed || !_foreground) return;
    _cancelScheduledTask();
    _scheduledTask = _scheduler.schedule(delay, () {
      _scheduledTask = null;
      if (retryDeadlineUtc != null &&
          !_clock.now().toUtc().isBefore(retryDeadlineUtc)) {
        _retryCount = 0;
        unawaited(_scheduleNextWindow());
        return;
      }
      unawaited(_runEvaluation());
    });
  }

  void _cancelScheduledTask() {
    _scheduledTask?.cancel();
    _scheduledTask = null;
  }
}
