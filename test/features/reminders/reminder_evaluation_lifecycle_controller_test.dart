import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/application/reminder_evaluation_coordinator.dart';
import 'package:momentum/features/reminders/application/reminder_evaluation_lifecycle_controller.dart';
import 'package:momentum/features/reminders/application/reminder_evaluation_result.dart';

void main() {
  late _FakeClock clock;
  late _FakeScheduler scheduler;
  late _FakeService service;
  late ReminderEvaluationLifecycleController controller;
  int errors = 0;

  setUp(() {
    clock = _FakeClock(DateTime.utc(2026, 12, 6, 9));
    scheduler = _FakeScheduler();
    service = _FakeService(clock);
    errors = 0;
    controller = ReminderEvaluationLifecycleController(
      evaluatePass: service.evaluatePass,
      nextWindowStart: service.nextWindowStart,
      clock: clock,
      scheduler: scheduler,
      onResult: (_) {},
      onError: (_, __) => errors++,
    );
  });

  tearDown(() => controller.dispose());

  test(
    'startup evaluates exactly once and schedules the next window',
    () async {
      await controller.start();
      await controller.start();

      expect(service.evaluationCount, 1);
      expect(scheduler.pendingCount, 1);
      expect(scheduler.active.single.delay, const Duration(hours: 1));
    },
  );

  test(
    'resume evaluates once and repeated resume callbacks are coalesced',
    () async {
      await controller.start();
      controller.pause();
      await controller.resume();
      await controller.resume();

      expect(service.evaluationCount, 2);
    },
  );

  test(
    'preference changes trigger a fresh pass and replace the timer',
    () async {
      await controller.start();
      final _FakeTask scheduled = scheduler.active.single;

      await controller.reevaluate();

      expect(scheduled.isCancelled, isTrue);
      expect(service.evaluationCount, 2);
      expect(scheduler.pendingCount, 1);
    },
  );

  test('no enabled future window leaves no foreground timer', () async {
    service.noNextWindow = true;

    await controller.start();

    expect(service.evaluationCount, 1);
    expect(scheduler.pendingCount, 0);
  });

  test('background lifecycle cancels its pending timer', () async {
    await controller.start();
    final _FakeTask task = scheduler.active.single;

    controller.pause();
    task.fire();
    await Future<void>.delayed(Duration.zero);

    expect(task.isCancelled, isTrue);
    expect(service.evaluationCount, 1);
  });

  test('timer evaluates at the next window and schedules again', () async {
    await controller.start();
    clock.value = DateTime.utc(2026, 12, 6, 10);
    scheduler.active.single.fire();
    await _flushMicrotasks();

    expect(service.evaluationCount, 2);
    expect(scheduler.pendingCount, 1);
    expect(scheduler.active.single.delay, const Duration(hours: 1));
  });

  test('known-safe failure retries within its grace period', () async {
    service.results.add(
      _result(
        ReminderEvaluationItem(
          outcome: ReminderEvaluationOutcome.error,
          safeToRetry: true,
          retryUntilUtc: clock.value.add(const Duration(minutes: 15)),
        ),
      ),
    );

    await controller.start();
    expect(scheduler.active.single.delay, const Duration(seconds: 30));

    clock.value = clock.value.add(const Duration(seconds: 30));
    scheduler.active.single.fire();
    await _flushMicrotasks();

    expect(service.evaluationCount, 2);
  });

  test('known-safe failure is not retried after grace expiry', () async {
    service.results.add(
      _result(
        ReminderEvaluationItem(
          outcome: ReminderEvaluationOutcome.error,
          safeToRetry: true,
          retryUntilUtc: clock.value.add(const Duration(minutes: 15)),
        ),
      ),
    );

    await controller.start();
    final _FakeTask retry = scheduler.active.single;
    clock.value = clock.value.add(const Duration(minutes: 15));
    retry.fire();
    await _flushMicrotasks();

    expect(service.evaluationCount, 1);
    expect(errors, 0);
    expect(scheduler.active.single.delay, const Duration(hours: 1));
  });

  test('ambiguous persistence outcome is not blindly retried', () async {
    service.results.add(
      _result(
        const ReminderEvaluationItem(
          outcome: ReminderEvaluationOutcome.ambiguousPersistence,
        ),
      ),
    );

    await controller.start();

    expect(service.evaluationCount, 1);
    expect(scheduler.active.single.delay, const Duration(hours: 1));
  });

  test('unresolved failure without a safe deadline is not retried', () async {
    service.results.add(
      _result(
        const ReminderEvaluationItem(
          outcome: ReminderEvaluationOutcome.unresolved,
          error: 'timezone and configured window could not be established',
        ),
      ),
    );

    await controller.start();

    expect(service.evaluationCount, 1);
    expect(scheduler.active.single.delay, const Duration(hours: 1));
  });

  test(
    'window scheduling retry recalculates without another evaluation',
    () async {
      service.nextWindowErrors.add(StateError('temporary timezone failure'));

      await controller.start();
      expect(errors, 1);
      expect(scheduler.active.single.delay, const Duration(seconds: 30));

      scheduler.active.single.fire();
      await _flushMicrotasks();

      expect(service.evaluationCount, 1);
      expect(scheduler.active.single.delay, const Duration(hours: 1));
    },
  );

  test(
    'a resume during evaluation queues a sequential pass, not overlap',
    () async {
      final Completer<ReminderEvaluationResult> firstPass =
          Completer<ReminderEvaluationResult>();
      service.pendingResults.add(firstPass);
      final Future<void> start = controller.start();
      controller.pause();
      final Future<void> resume = controller.resume();

      expect(service.activeEvaluations, 1);
      firstPass.complete(_result());
      await start;
      await resume;
      await _flushMicrotasks();

      expect(service.maxConcurrentEvaluations, 1);
      expect(service.evaluationCount, 2);
    },
  );

  test(
    'disposal cancels pending timer and prevents future evaluation',
    () async {
      await controller.start();
      final _FakeTask task = scheduler.active.single;

      controller.dispose();
      task.fire();
      await _flushMicrotasks();

      expect(task.isCancelled, isTrue);
      expect(service.evaluationCount, 1);
      expect(scheduler.pendingCount, 0);
    },
  );
}

Future<void> _flushMicrotasks() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

ReminderEvaluationResult _result([
  ReminderEvaluationItem item = const ReminderEvaluationItem(
    outcome: ReminderEvaluationOutcome.skipped,
  ),
]) => ReminderEvaluationResult(
  timezoneIdentifier: 'Etc/UTC',
  localDateKey: '2026-12-06',
  items: <ReminderEvaluationItem>[item],
);

class _FakeClock implements ReminderEvaluationClock {
  _FakeClock(this.value);

  DateTime value;

  @override
  DateTime now() => value;
}

class _FakeService {
  _FakeService(this.clock);

  final _FakeClock clock;
  final List<ReminderEvaluationResult> results = <ReminderEvaluationResult>[];
  final List<Object> nextWindowErrors = <Object>[];
  final List<Completer<ReminderEvaluationResult>> pendingResults =
      <Completer<ReminderEvaluationResult>>[];
  int evaluationCount = 0;
  int activeEvaluations = 0;
  int maxConcurrentEvaluations = 0;

  Future<ReminderEvaluationResult> evaluatePass() async {
    evaluationCount++;
    activeEvaluations++;
    if (activeEvaluations > maxConcurrentEvaluations) {
      maxConcurrentEvaluations = activeEvaluations;
    }
    try {
      if (pendingResults.isNotEmpty) {
        return await pendingResults.removeAt(0).future;
      }
      if (results.isNotEmpty) return results.removeAt(0);
      return _result();
    } finally {
      activeEvaluations--;
    }
  }

  bool noNextWindow = false;

  Future<DateTime?> nextWindowStart() async {
    if (nextWindowErrors.isNotEmpty) {
      throw nextWindowErrors.removeAt(0);
    }
    if (noNextWindow) return null;
    return clock.now().add(const Duration(hours: 1));
  }
}

class _FakeScheduler implements ReminderEvaluationScheduler {
  final List<_FakeTask> pending = <_FakeTask>[];

  List<_FakeTask> get active =>
      pending.where((task) => !task.isCancelled).toList();

  int get pendingCount => pending.where((task) => !task.isCancelled).length;

  @override
  ReminderScheduledTask schedule(Duration delay, void Function() callback) {
    final _FakeTask task = _FakeTask(delay, callback);
    pending.add(task);
    return task;
  }
}

class _FakeTask implements ReminderScheduledTask {
  _FakeTask(this.delay, this.callback);

  final Duration delay;
  final void Function() callback;
  bool isCancelled = false;

  void fire() {
    if (!isCancelled) callback();
    isCancelled = true;
  }

  @override
  void cancel() => isCancelled = true;
}
