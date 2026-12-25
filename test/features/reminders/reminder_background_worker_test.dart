import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart'
    hide ReminderCheckInRecord, Task;
import 'package:momentum/features/reminders/application/reminder_background_worker.dart';
import 'package:momentum/features/reminders/application/reminder_evaluation_coordinator.dart';
import 'package:momentum/features/reminders/application/reminder_execution_diagnostics.dart';
import 'package:momentum/features/reminders/application/reminder_notification_delivery_service.dart';
import 'package:momentum/features/reminders/application/reminder_work_attempts.dart';
import 'package:momentum/features/reminders/data/drift_reminder_execution_diagnostic_store.dart';
import 'package:momentum/features/reminders/data/drift_reminder_repository.dart';
import 'package:momentum/features/reminders/data/drift_reminder_work_attempt_store.dart';
import 'package:momentum/features/reminders/data/reminder_notification_service.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_record.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';
import 'package:momentum/features/reminders/domain/reminder_notification_capability.dart';
import 'package:momentum/features/tasks/domain/task.dart';

import '../../helpers/fake_reminder_notification_adapter.dart';
import '../../helpers/fake_task_repository.dart';

void main() {
  late AppDatabase database;
  late DriftReminderRepository repository;
  late DriftReminderWorkAttemptStore attemptStore;
  late FakeTaskRepository taskRepository;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftReminderRepository(database);
    attemptStore = DriftReminderWorkAttemptStore(database);
    taskRepository = FakeTaskRepository();
    await attemptStore.prepareTarget(
      localDateKey: '2026-12-06',
      windowId: 'morning_overview',
      scheduledStartUtcMs: DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch,
      originalExpiryUtcMs: DateTime.utc(
        2026,
        12,
        6,
        9,
        15,
      ).millisecondsSinceEpoch,
      nowUtcMs: DateTime.utc(2026, 12, 6, 8, 50).millisecondsSinceEpoch,
    );
  });

  tearDown(() async {
    taskRepository.dispose();
    await database.close();
  });

  test(
    'evaluates only the requested opportunity and closes dependencies',
    () async {
      await repository.setRemindersEnabled(true);
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
      final ReminderEvaluationCoordinator coordinator = _coordinator(
        repository: repository,
        clock: clock,
        tasks: taskRepository,
      );
      int closeCalls = 0;
      final List<String> reconciledNames = <String>[];
      final ReminderBackgroundEvaluationWorker worker =
          ReminderBackgroundEvaluationWorker(
            openDependencies: () async => ReminderBackgroundWorkDependencies(
              coordinator: coordinator,
              attemptStore: attemptStore,
              notificationDeliveryService: _deliveryService(
                repository: repository,
                coordinator: coordinator,
                clock: clock,
                attemptStore: attemptStore,
              ),
              notificationService: _notificationService(),
              clock: clock,
              reconcile: (String runningUniqueName) async {
                reconciledNames.add(runningUniqueName);
              },
              close: () async => closeCalls++,
            ),
          );

      final ReminderBackgroundWorkResult outcome = await worker.run(
        _input('2026-12-06', 'morning_overview'),
      );

      expect(outcome.outcome, ReminderBackgroundWorkOutcome.succeeded);
      expect(closeCalls, 1);
      expect(reconciledNames, <String>[
        'momentum.reminder.2026-12-06.morning_overview',
      ]);
      final records = await database
          .select(database.reminderCheckInRecords)
          .get();
      expect(records, hasLength(1));
      expect(records.single.windowId, 'morning_overview');
      expect(records.single.decisionCode, 'no_pending_tasks');
    },
  );

  test(
    'headless worker uses the same aggregate task-context content',
    () async {
      await repository.setRemindersEnabled(true);
      taskRepository.replaceTasks(<Task>[
        Task(
          id: 'headless-private-id',
          title: 'Headless private title',
          description: 'Headless private description',
          status: TaskStatus.pending,
          priority: TaskPriority.high,
          plannedDate: DateTime(2026, 12, 6),
          goalId: 'headless-private-goal',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ]);
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
      final FakeReminderNotificationAdapter adapter =
          FakeReminderNotificationAdapter();
      final ReminderBackgroundEvaluationWorker worker = _worker(
        repository: repository,
        attemptStore: attemptStore,
        clock: clock,
        taskRepository: taskRepository,
        adapter: adapter,
      );

      final ReminderBackgroundWorkResult result = await worker.run(
        _input('2026-12-06', 'morning_overview'),
      );

      expect(result.outcome, ReminderBackgroundWorkOutcome.succeeded);
      expect(adapter.showCalls, 1);
      expect(
        adapter.lastBody,
        '1 task planned for today. Choose a first focus.',
      );
      expect(adapter.lastBody, isNot(contains('headless-private')));
    },
  );

  test(
    'records worker entry and disabled eligibility with one correlation',
    () async {
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
      final DriftReminderExecutionDiagnosticStore diagnosticStore =
          DriftReminderExecutionDiagnosticStore(database);
      final ReminderBackgroundEvaluationWorker worker = _worker(
        repository: repository,
        attemptStore: attemptStore,
        clock: clock,
        taskRepository: taskRepository,
        diagnosticStore: diagnosticStore,
        nowUtc: () => clock.now().toUtc(),
        executionIdFactory: () => 'execution-test',
      );

      final ReminderBackgroundWorkResult result = await worker.run(
        _input('2026-12-06', 'morning_overview'),
      );
      final List<ReminderExecutionDiagnosticEvent> events =
          await diagnosticStore.getForOpportunity(
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
          );
      final ReminderExecutionDiagnosticEvent entry = events.firstWhere(
        (ReminderExecutionDiagnosticEvent event) =>
            event.type == ReminderExecutionDiagnosticType.workerEntered,
      );
      final ReminderExecutionDiagnosticEvent eligibility = events.firstWhere(
        (ReminderExecutionDiagnosticEvent event) =>
            event.type ==
            ReminderExecutionDiagnosticType.eligibilityEvaluationCompleted,
      );
      final ReminderExecutionDiagnosticEvent completed = events.lastWhere(
        (ReminderExecutionDiagnosticEvent event) =>
            event.type == ReminderExecutionDiagnosticType.workerCompleted,
      );

      expect(result.outcome, ReminderBackgroundWorkOutcome.succeeded);
      expect(entry.occurredAtUtc, clock.now().toUtc());
      expect(
        entry.opportunityKey,
        'momentum.reminder.2026-12-06.morning_overview',
      );
      expect(events.map((event) => event.executionId).toSet(), <String?>{
        'execution-test',
      });
      expect(eligibility.reasonCode, 'reminders_disabled');
      expect(completed.outcomeCode, 'succeeded');
      expect(completed.reasonCode, 'reminders_disabled');
    },
  );

  test(
    'records a zero-count skip while WorkManager outcome stays successful',
    () async {
      await repository.setRemindersEnabled(true);
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
      final DriftReminderExecutionDiagnosticStore diagnosticStore =
          DriftReminderExecutionDiagnosticStore(database);
      final ReminderBackgroundEvaluationWorker worker = _worker(
        repository: repository,
        attemptStore: attemptStore,
        clock: clock,
        taskRepository: taskRepository,
        diagnosticStore: diagnosticStore,
        nowUtc: () => clock.now().toUtc(),
      );

      final ReminderBackgroundWorkResult result = await worker.run(
        _input('2026-12-06', 'morning_overview'),
      );
      final List<ReminderExecutionDiagnosticEvent> events =
          await diagnosticStore.getForOpportunity(
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
          );
      final ReminderExecutionDiagnosticEvent eligibility = events.firstWhere(
        (ReminderExecutionDiagnosticEvent event) =>
            event.type ==
            ReminderExecutionDiagnosticType.eligibilityEvaluationCompleted,
      );
      final ReminderExecutionDiagnosticEvent completed = events.lastWhere(
        (ReminderExecutionDiagnosticEvent event) =>
            event.type == ReminderExecutionDiagnosticType.workerCompleted,
      );

      expect(result.outcome, ReminderBackgroundWorkOutcome.succeeded);
      expect(eligibility.reasonCode, 'no_pending_tasks');
      expect(eligibility.eligiblePendingTaskCount, 0);
      expect(completed.outcomeCode, 'succeeded');
      expect(completed.reasonCode, 'no_pending_tasks');
    },
  );

  test('records an expired opportunity skip before evaluation', () async {
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 15));
    final DriftReminderExecutionDiagnosticStore diagnosticStore =
        DriftReminderExecutionDiagnosticStore(database);
    final ReminderBackgroundEvaluationWorker worker = _worker(
      repository: repository,
      attemptStore: attemptStore,
      clock: clock,
      taskRepository: taskRepository,
      diagnosticStore: diagnosticStore,
      nowUtc: () => clock.now().toUtc(),
    );

    final ReminderBackgroundWorkResult result = await worker.run(
      _input('2026-12-06', 'morning_overview'),
    );
    final List<ReminderExecutionDiagnosticEvent> events = await diagnosticStore
        .getForOpportunity(
          localDateKey: '2026-12-06',
          windowId: 'morning_overview',
        );
    final ReminderExecutionDiagnosticEvent skip = events.firstWhere(
      (ReminderExecutionDiagnosticEvent event) =>
          event.type == ReminderExecutionDiagnosticType.deliverySkipped,
    );

    expect(result.outcome, ReminderBackgroundWorkOutcome.succeeded);
    expect(skip.reasonCode, 'opportunity_expired_before_reservation');
    expect(skip.opportunityExpired, isTrue);
    expect(
      events.where(
        (ReminderExecutionDiagnosticEvent event) =>
            event.type ==
            ReminderExecutionDiagnosticType.eligibilityEvaluationStarted,
      ),
      isEmpty,
    );
  });

  test('late work delivers within the durable catch-up deadline', () async {
    await repository.setRemindersEnabled(true);
    taskRepository = FakeTaskRepository(
      tasks: <Task>[
        Task(
          id: 'unplanned-pending',
          title: 'unplanned-pending',
          status: TaskStatus.pending,
          priority: TaskPriority.medium,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ],
    );
    final int catchUpUntil = DateTime.utc(
      2026,
      12,
      6,
      15,
    ).millisecondsSinceEpoch;
    await attemptStore.prepareTarget(
      localDateKey: '2026-12-06',
      windowId: 'morning_overview',
      scheduledStartUtcMs: DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch,
      originalExpiryUtcMs: DateTime.utc(
        2026,
        12,
        6,
        9,
        15,
      ).millisecondsSinceEpoch,
      catchUpUntilUtcMs: catchUpUntil,
      nowUtcMs: DateTime.utc(2026, 12, 6, 9, 20).millisecondsSinceEpoch,
    );
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 20));
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter();

    final ReminderBackgroundWorkResult result =
        await _worker(
          repository: repository,
          attemptStore: attemptStore,
          clock: clock,
          taskRepository: taskRepository,
          adapter: adapter,
          localNow: DateTime(2026, 12, 6, 9, 20),
        ).run(
          _input(
            '2026-12-06',
            'morning_overview',
            catchUpUntilUtcMs: catchUpUntil,
          ),
        );

    expect(result.outcome, ReminderBackgroundWorkOutcome.succeeded);
    expect(adapter.showCalls, 1);
    expect(
      await attemptStore.getOpportunityState(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
      ),
      ReminderOpportunityState.platformAccepted,
    );
  });

  test('legacy work input uses its durable catch-up deadline', () async {
    await repository.setRemindersEnabled(true);
    taskRepository.dispose();
    taskRepository = FakeTaskRepository(
      tasks: <Task>[
        Task(
          id: 'legacy-catch-up-pending',
          title: 'legacy-catch-up-pending',
          status: TaskStatus.pending,
          priority: TaskPriority.medium,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ],
    );
    final int catchUpUntilUtcMs = DateTime.utc(
      2026,
      12,
      6,
      15,
    ).millisecondsSinceEpoch;
    await attemptStore.prepareTarget(
      localDateKey: '2026-12-06',
      windowId: 'morning_overview',
      scheduledStartUtcMs: DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch,
      originalExpiryUtcMs: DateTime.utc(
        2026,
        12,
        6,
        9,
        15,
      ).millisecondsSinceEpoch,
      catchUpUntilUtcMs: catchUpUntilUtcMs,
      nowUtcMs: DateTime.utc(2026, 12, 6, 9, 20).millisecondsSinceEpoch,
    );
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter();

    final ReminderBackgroundWorkResult result = await _worker(
      repository: repository,
      attemptStore: attemptStore,
      clock: _FixedClock(DateTime.utc(2026, 12, 6, 9, 20)),
      taskRepository: taskRepository,
      adapter: adapter,
      localNow: DateTime(2026, 12, 6, 9, 20),
    ).run(_input('2026-12-06', 'morning_overview'));

    expect(result.outcome, ReminderBackgroundWorkOutcome.succeeded);
    expect(adapter.showCalls, 1);
    expect(
      await attemptStore.getOpportunityState(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
      ),
      ReminderOpportunityState.platformAccepted,
    );
  });

  test('work is rejected at the exact catch-up deadline', () async {
    await repository.setRemindersEnabled(true);
    final int catchUpUntilUtcMs = DateTime.utc(
      2026,
      12,
      6,
      15,
    ).millisecondsSinceEpoch;
    await attemptStore.prepareTarget(
      localDateKey: '2026-12-06',
      windowId: 'morning_overview',
      scheduledStartUtcMs: DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch,
      originalExpiryUtcMs: DateTime.utc(
        2026,
        12,
        6,
        9,
        15,
      ).millisecondsSinceEpoch,
      catchUpUntilUtcMs: catchUpUntilUtcMs,
      nowUtcMs: DateTime.utc(2026, 12, 6, 9, 20).millisecondsSinceEpoch,
    );
    taskRepository = FakeTaskRepository(
      tasks: <Task>[
        Task(
          id: 'pending-at-deadline',
          title: 'pending-at-deadline',
          status: TaskStatus.pending,
          priority: TaskPriority.medium,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ],
    );
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter();
    final ReminderBackgroundWorkResult result =
        await _worker(
          repository: repository,
          attemptStore: attemptStore,
          clock: _FixedClock(DateTime.utc(2026, 12, 6, 15)),
          taskRepository: taskRepository,
          adapter: adapter,
          localNow: DateTime(2026, 12, 6, 15),
        ).run(
          _input(
            '2026-12-06',
            'morning_overview',
            catchUpUntilUtcMs: catchUpUntilUtcMs,
          ),
        );

    expect(result.outcome, ReminderBackgroundWorkOutcome.succeeded);
    expect(adapter.showCalls, 0);
    expect(
      await attemptStore.getOpportunityState(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
      ),
      ReminderOpportunityState.expired,
    );
  });

  for (final int missedWindowCount in <int>[2, 3]) {
    test(
      '$missedWindowCount missed windows coalesce to one delivery',
      () async {
        await repository.setRemindersEnabled(true);
        taskRepository.dispose();
        taskRepository = FakeTaskRepository(
          tasks: <Task>[
            Task(
              id: 'pending-coalesced',
              title: 'pending-coalesced',
              status: TaskStatus.pending,
              priority: TaskPriority.medium,
              createdAt: DateTime(2026, 1, 1),
              updatedAt: DateTime(2026, 1, 1),
            ),
          ],
        );
        final List<(String, int)> missedWindows = <(String, int)>[
          ('morning_overview', 9),
          ('afternoon_progress', 10),
          ('evening_progress', 11),
        ].take(missedWindowCount).toList();
        final int catchUpUntilUtcMs = DateTime.utc(
          2026,
          12,
          6,
          15,
        ).millisecondsSinceEpoch;
        for (final (String windowId, int hour) in missedWindows) {
          final DateTime start = DateTime.utc(2026, 12, 6, hour);
          await attemptStore.prepareTarget(
            localDateKey: '2026-12-06',
            windowId: windowId,
            scheduledStartUtcMs: start.millisecondsSinceEpoch,
            originalExpiryUtcMs: start
                .add(const Duration(minutes: 15))
                .millisecondsSinceEpoch,
            catchUpUntilUtcMs: catchUpUntilUtcMs,
            nowUtcMs: DateTime.utc(2026, 12, 6, 8).millisecondsSinceEpoch,
          );
        }
        final DateTime futureStart = DateTime.utc(2026, 12, 6, 13);
        await attemptStore.prepareTarget(
          localDateKey: '2026-12-06',
          windowId: 'day_wrap_up',
          scheduledStartUtcMs: futureStart.millisecondsSinceEpoch,
          originalExpiryUtcMs: futureStart
              .add(const Duration(minutes: 15))
              .millisecondsSinceEpoch,
          catchUpUntilUtcMs: DateTime.utc(
            2026,
            12,
            6,
            19,
          ).millisecondsSinceEpoch,
          nowUtcMs: DateTime.utc(2026, 12, 6, 8).millisecondsSinceEpoch,
        );
        final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 12));
        final DriftReminderExecutionDiagnosticStore diagnosticStore =
            DriftReminderExecutionDiagnosticStore(database);
        final FakeReminderNotificationAdapter adapter =
            FakeReminderNotificationAdapter();
        final ReminderBackgroundEvaluationWorker worker = _worker(
          repository: repository,
          attemptStore: attemptStore,
          clock: clock,
          taskRepository: taskRepository,
          adapter: adapter,
          diagnosticStore: diagnosticStore,
          localNow: DateTime(2026, 12, 6, 12),
        );
        final (String primaryWindowId, int primaryHour) = missedWindows.first;
        final DateTime primaryStart = DateTime.utc(2026, 12, 6, primaryHour);

        final ReminderBackgroundWorkResult primaryResult = await worker.run(
          _input(
            '2026-12-06',
            primaryWindowId,
            scheduledStartUtc: primaryStart,
            catchUpUntilUtcMs: catchUpUntilUtcMs,
          ),
        );

        expect(primaryResult.outcome, ReminderBackgroundWorkOutcome.succeeded);
        expect(adapter.showCalls, 1);
        expect(
          await attemptStore.getOpportunityState(
            localDateKey: '2026-12-06',
            windowId: 'day_wrap_up',
          ),
          ReminderOpportunityState.pending,
        );
        for (final (String windowId, int hour) in missedWindows.skip(1)) {
          final DateTime start = DateTime.utc(2026, 12, 6, hour);
          expect(
            await attemptStore.getOpportunityState(
              localDateKey: '2026-12-06',
              windowId: windowId,
            ),
            ReminderOpportunityState.superseded,
          );
          final List<ReminderExecutionDiagnosticEvent> events =
              await diagnosticStore.getForOpportunity(
                localDateKey: '2026-12-06',
                windowId: windowId,
              );
          final ReminderExecutionDiagnosticEvent skip = events.singleWhere(
            (ReminderExecutionDiagnosticEvent event) =>
                event.type == ReminderExecutionDiagnosticType.deliverySkipped,
          );
          expect(skip.reasonCode, 'coalesced_into_$primaryWindowId');
          expect(skip.scheduledStartUtcMs, start.millisecondsSinceEpoch);
          expect(skip.catchUpUntilUtcMs, catchUpUntilUtcMs);
          expect(
            skip.originalExpiryUtcMs,
            start.add(const Duration(minutes: 15)).millisecondsSinceEpoch,
          );

          final ReminderBackgroundWorkResult siblingResult = await worker.run(
            _input(
              '2026-12-06',
              windowId,
              scheduledStartUtc: start,
              catchUpUntilUtcMs: catchUpUntilUtcMs,
            ),
          );
          expect(siblingResult.completionReason, 'opportunity_coalesced');
          expect(adapter.showCalls, 1);
        }
      },
    );
  }

  test(
    'persists worker entry when headless dependencies fail to initialize',
    () async {
      final DriftReminderExecutionDiagnosticStore diagnosticStore =
          DriftReminderExecutionDiagnosticStore(database);
      int diagnosticCloseCalls = 0;
      final ReminderBackgroundEvaluationWorker worker =
          ReminderBackgroundEvaluationWorker(
            openDiagnosticConnection: () async =>
                ReminderExecutionDiagnosticConnection(
                  store: diagnosticStore,
                  close: () async => diagnosticCloseCalls++,
                ),
            openDependenciesWithDiagnostics: (_) async =>
                throw StateError('dependency initialization failed'),
            nowUtc: () => DateTime.utc(2026, 12, 6, 9, 5),
          );

      final ReminderBackgroundWorkResult result = await worker.run(
        _input('2026-12-06', 'morning_overview'),
      );
      final List<ReminderExecutionDiagnosticEvent> events =
          await diagnosticStore.getForOpportunity(
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
          );

      expect(result.outcome, ReminderBackgroundWorkOutcome.terminalFailure);
      expect(
        events.map((ReminderExecutionDiagnosticEvent event) => event.type),
        containsAll(<ReminderExecutionDiagnosticType>[
          ReminderExecutionDiagnosticType.workerEntered,
          ReminderExecutionDiagnosticType.dependenciesReady,
          ReminderExecutionDiagnosticType.workerCompleted,
        ]),
      );
      expect(
        events
            .firstWhere(
              (ReminderExecutionDiagnosticEvent event) =>
                  event.type ==
                  ReminderExecutionDiagnosticType.dependenciesReady,
            )
            .outcomeCode,
        'failed',
      );
      expect(
        events
            .lastWhere(
              (ReminderExecutionDiagnosticEvent event) =>
                  event.type == ReminderExecutionDiagnosticType.workerCompleted,
            )
            .outcomeCode,
        'terminalFailure',
      );
      expect(diagnosticCloseCalls, 1);
    },
  );

  test('stale work input skips without claiming an opportunity', () async {
    await repository.setRemindersEnabled(true);
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final ReminderBackgroundEvaluationWorker worker = _worker(
      repository: repository,
      attemptStore: attemptStore,
      clock: clock,
      taskRepository: taskRepository,
    );

    final ReminderBackgroundWorkResult outcome = await worker.run(
      _input('2026-12-05', 'morning_overview'),
    );

    expect(outcome.outcome, ReminderBackgroundWorkOutcome.succeeded);
    expect(
      await database.select(database.reminderCheckInRecords).get(),
      isEmpty,
    );
  });

  test('known-safe failure retries only before its grace expiry', () async {
    final _FailingLookupRepository failingRepository = _FailingLookupRepository(
      database,
    )..failuresRemaining = 1;
    await failingRepository.setRemindersEnabled(true);
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final ReminderBackgroundEvaluationWorker worker = _worker(
      repository: failingRepository,
      attemptStore: attemptStore,
      clock: clock,
      taskRepository: taskRepository,
    );

    final ReminderBackgroundWorkResult outcome = await worker.run(
      _input('2026-12-06', 'morning_overview'),
    );

    expect(outcome.outcome, ReminderBackgroundWorkOutcome.retryableFailure);
  });

  test('failure observed exactly at expiry is not retried', () async {
    final _FailingLookupRepository failingRepository = _FailingLookupRepository(
      database,
    )..failuresRemaining = 1;
    await failingRepository.setRemindersEnabled(true);
    final _SequenceClock clock = _SequenceClock(<DateTime>[
      DateTime.utc(2026, 12, 6, 9, 5),
      DateTime.utc(2026, 12, 6, 9, 5),
      DateTime.utc(2026, 12, 6, 9, 15),
    ]);
    final ReminderBackgroundEvaluationWorker worker = _worker(
      repository: failingRepository,
      attemptStore: attemptStore,
      clock: clock,
      taskRepository: taskRepository,
    );

    final ReminderBackgroundWorkResult outcome = await worker.run(
      _input('2026-12-06', 'morning_overview'),
    );

    expect(outcome.outcome, ReminderBackgroundWorkOutcome.terminalFailure);
  });

  test(
    'WorkManager result mapping distinguishes success retry and failure',
    () {
      expect(
        mapReminderBackgroundWorkResult(
          const ReminderBackgroundWorkResult.succeeded(),
        ),
        isTrue,
      );
      expect(
        mapReminderBackgroundWorkResult(
          ReminderBackgroundWorkResult.retryableFailure(
            error: StateError('temporary'),
          ),
        ),
        isFalse,
      );
      final StateError cause = StateError('permanent');
      expect(
        () => mapReminderBackgroundWorkResult(
          ReminderBackgroundWorkResult.terminalFailure(
            error: cause,
            stackTrace: StackTrace.current,
          ),
        ),
        throwsA(
          isA<ReminderBackgroundTerminalException>().having(
            (ReminderBackgroundTerminalException error) => error.cause,
            'cause',
            same(cause),
          ),
        ),
      );
    },
  );

  test('attempt reservation failure is terminal and does not retry', () async {
    await repository.setRemindersEnabled(true);
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    int reconciliationCalls = 0;
    final ReminderBackgroundEvaluationWorker worker =
        ReminderBackgroundEvaluationWorker(
          openDependencies: () async => ReminderBackgroundWorkDependencies(
            coordinator: _coordinator(
              repository: repository,
              clock: clock,
              tasks: taskRepository,
            ),
            attemptStore: _FailingAttemptStore(),
            notificationDeliveryService: _deliveryService(
              repository: repository,
              coordinator: _coordinator(
                repository: repository,
                clock: clock,
                tasks: taskRepository,
              ),
              clock: clock,
            ),
            notificationService: _notificationService(),
            clock: clock,
            reconcile: (_) async => reconciliationCalls++,
            close: () async {},
          ),
        );

    final ReminderBackgroundWorkResult result = await worker.run(
      _input('2026-12-06', 'morning_overview'),
    );

    expect(result.outcome, ReminderBackgroundWorkOutcome.terminalFailure);
    expect(reconciliationCalls, 1);
    expect(
      (await database.select(database.reminderWorkAttempts).get())
          .single
          .attemptCount,
      0,
    );
    expect(
      () => mapReminderBackgroundWorkResult(result),
      throwsA(isA<ReminderBackgroundTerminalException>()),
    );
  });

  test(
    'duplicate in-progress worker retries without consuming an attempt',
    () async {
      await repository.setRemindersEnabled(true);
      final ReminderWorkAttemptTarget target = ReminderWorkAttemptTarget(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
        scheduledStartUtcMs: DateTime.utc(
          2026,
          12,
          6,
          9,
        ).millisecondsSinceEpoch,
        originalExpiryUtcMs: DateTime.utc(
          2026,
          12,
          6,
          9,
          15,
        ).millisecondsSinceEpoch,
      );
      final ReminderWorkAttemptReservation active = await attemptStore
          .reserveExecution(
            target: target,
            nowUtcMs: DateTime.utc(2026, 12, 6, 9, 5).millisecondsSinceEpoch,
          );
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
      final ReminderBackgroundEvaluationWorker worker = _worker(
        repository: repository,
        attemptStore: attemptStore,
        clock: clock,
        taskRepository: taskRepository,
      );

      final ReminderBackgroundWorkResult result = await worker.run(
        _input('2026-12-06', 'morning_overview'),
      );

      expect(active.status, ReminderWorkAttemptReservationStatus.reserved);
      expect(result.outcome, ReminderBackgroundWorkOutcome.retryableFailure);
      expect(
        (await database.select(database.reminderWorkAttempts).get())
            .single
            .attemptCount,
        1,
      );
      await attemptStore.finishExecution(
        target: target,
        nowUtcMs: DateTime.utc(2026, 12, 6, 9, 5).millisecondsSinceEpoch,
      );
    },
  );

  test('retry budget stays at three executions', () async {
    final _FailingLookupRepository failingRepository = _FailingLookupRepository(
      database,
    )..failuresRemaining = 3;
    await failingRepository.setRemindersEnabled(true);
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final ReminderBackgroundEvaluationWorker worker = _worker(
      repository: failingRepository,
      attemptStore: attemptStore,
      clock: clock,
      taskRepository: taskRepository,
    );

    expect(
      (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.retryableFailure,
    );
    expect(
      (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.retryableFailure,
    );
    final ReminderBackgroundWorkResult third = await worker.run(
      _input('2026-12-06', 'morning_overview'),
    );
    expect(third.outcome, ReminderBackgroundWorkOutcome.terminalFailure);
    expect(
      (await database.select(database.reminderWorkAttempts).get())
          .single
          .attemptCount,
      3,
    );
  });

  test('changed window time cannot extend the original retry expiry', () async {
    final _FailingLookupRepository changingRepository =
        _FailingLookupRepository(database)..failuresRemaining = 1;
    await changingRepository.setRemindersEnabled(true);
    final ReminderBackgroundEvaluationWorker firstWorker = _worker(
      repository: changingRepository,
      attemptStore: attemptStore,
      clock: _FixedClock(DateTime.utc(2026, 12, 6, 9, 5)),
      taskRepository: taskRepository,
    );

    expect(
      (await firstWorker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.retryableFailure,
    );
    await changingRepository.updateWindowPreference(
      windowId: 'morning_overview',
      localMinuteOfDay: 550,
    );
    final ReminderBackgroundEvaluationWorker afterExpiryWorker = _worker(
      repository: changingRepository,
      attemptStore: attemptStore,
      clock: _FixedClock(DateTime.utc(2026, 12, 6, 9, 15)),
      taskRepository: taskRepository,
    );

    expect(
      (await afterExpiryWorker.run(
        _input('2026-12-06', 'morning_overview'),
      )).outcome,
      ReminderBackgroundWorkOutcome.succeeded,
    );
    expect(
      await database.select(database.reminderCheckInRecords).get(),
      isEmpty,
    );
    final ReminderWorkAttempt attempt = await database
        .select(database.reminderWorkAttempts)
        .getSingle();
    expect(
      attempt.originalExpiryUtcMs,
      DateTime.utc(2026, 12, 6, 9, 15).millisecondsSinceEpoch,
    );
    expect(attempt.attemptCount, 1);
  });

  test(
    'reconciliation failure retries without replacing the committed decision',
    () async {
      await repository.setRemindersEnabled(true);
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
      int failuresRemaining = 1;
      final ReminderBackgroundEvaluationWorker worker = _worker(
        repository: repository,
        attemptStore: attemptStore,
        clock: clock,
        taskRepository: taskRepository,
        reconcile: (_) async {
          if (failuresRemaining > 0) {
            failuresRemaining--;
            throw StateError('transient schedule reconciliation failure');
          }
        },
      );

      expect(
        (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
        ReminderBackgroundWorkOutcome.retryableFailure,
      );
      final ReminderCheckInRecord authoritative = (await repository
          .getCheckInRecord(
            localDateKey: '2026-12-06',
            windowId: 'morning_overview',
          ))!;
      expect(
        (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
        ReminderBackgroundWorkOutcome.succeeded,
      );
      expect(
        await repository.getCheckInRecord(
          localDateKey: '2026-12-06',
          windowId: 'morning_overview',
        ),
        authoritative,
      );
    },
  );

  test('an exhausted worker reconciles future opportunities', () async {
    await repository.setRemindersEnabled(true);
    final ReminderWorkAttemptTarget target = ReminderWorkAttemptTarget(
      localDateKey: '2026-12-06',
      windowId: 'morning_overview',
      scheduledStartUtcMs: DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch,
      originalExpiryUtcMs: DateTime.utc(
        2026,
        12,
        6,
        9,
        15,
      ).millisecondsSinceEpoch,
    );
    for (int attempt = 0; attempt < 3; attempt++) {
      await attemptStore.reserveExecution(
        target: target,
        nowUtcMs: DateTime.utc(2026, 12, 6, 9, 5).millisecondsSinceEpoch,
      );
      await attemptStore.finishExecution(
        target: target,
        nowUtcMs: DateTime.utc(2026, 12, 6, 9, 5).millisecondsSinceEpoch,
      );
    }

    int reconciliationCalls = 0;
    final ReminderBackgroundWorkResult result = await _worker(
      repository: repository,
      attemptStore: attemptStore,
      clock: _FixedClock(DateTime.utc(2026, 12, 6, 9, 5)),
      taskRepository: taskRepository,
      reconcile: (_) async => reconciliationCalls++,
    ).run(_input('2026-12-06', 'morning_overview'));

    expect(result.outcome, ReminderBackgroundWorkOutcome.terminalFailure);
    expect(reconciliationCalls, 1);
    expect(
      (await database.select(database.reminderWorkAttempts).getSingle())
          .attemptCount,
      3,
    );
  });

  test('global opt-out during worker startup prevents delivery', () async {
    await repository.setRemindersEnabled(true);
    await taskRepository.create(
      TaskDraft(title: 'Private task', plannedDate: DateTime(2026, 12, 6)),
    );
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter();
    int reconciliationCalls = 0;
    final ReminderBackgroundEvaluationWorker worker = _worker(
      repository: repository,
      attemptStore: _DisableAfterReserveStore(database, repository),
      clock: clock,
      taskRepository: taskRepository,
      adapter: adapter,
      reconcile: (_) async => reconciliationCalls++,
    );

    final ReminderBackgroundWorkResult result = await worker.run(
      _input('2026-12-06', 'morning_overview'),
    );

    expect(result.outcome, ReminderBackgroundWorkOutcome.succeeded);
    expect(adapter.showCalls, 0);
    expect(
      await database.select(database.reminderCheckInRecords).get(),
      isEmpty,
    );
    expect(reconciliationCalls, 1);
  });

  test('foreground and worker paths share the delivery ledger', () async {
    await repository.setRemindersEnabled(true);
    await taskRepository.create(
      TaskDraft(title: 'Private task', plannedDate: DateTime(2026, 12, 6)),
    );
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final ReminderEvaluationCoordinator coordinator = _coordinator(
      repository: repository,
      clock: clock,
      tasks: taskRepository,
    );
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter();
    final ReminderNotificationDeliveryService deliveryService =
        _deliveryService(
          repository: repository,
          coordinator: coordinator,
          clock: clock,
          adapter: adapter,
        );

    final evaluation = await coordinator.evaluatePass();
    final record = evaluation.items
        .firstWhere((item) => item.window?.id == 'morning_overview')
        .record!;

    final ReminderBackgroundEvaluationWorker worker =
        ReminderBackgroundEvaluationWorker(
          openDependencies: () async => ReminderBackgroundWorkDependencies(
            coordinator: coordinator,
            attemptStore: attemptStore,
            notificationDeliveryService: deliveryService,
            notificationService: _notificationService(adapter: adapter),
            clock: clock,
            reconcile: (_) async {},
            close: () async {},
          ),
        );
    await worker.run(_input('2026-12-06', 'morning_overview'));
    await deliveryService.deliverPersisted(
      localDateKey: record.localDateKey,
      windowId: record.windowId,
    );

    expect(adapter.showCalls, 1);
    expect(adapter.lastBody, '1 task planned for today. Choose a first focus.');
    expect(
      (await repository.getCheckInRecord(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
      ))?.state,
      ReminderCheckInState.acceptedByPlatform,
    );
  });

  test(
    'ambiguous persistence preserves the record and is never retried',
    () async {
      final _CommitThenThrowRepository ambiguousRepository =
          _CommitThenThrowRepository(database);
      await ambiguousRepository.setRemindersEnabled(true);
      final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
      final ReminderBackgroundEvaluationWorker worker = _worker(
        repository: ambiguousRepository,
        attemptStore: attemptStore,
        clock: clock,
        taskRepository: taskRepository,
      );

      final ReminderBackgroundWorkResult outcome = await worker.run(
        _input('2026-12-06', 'morning_overview'),
      );

      expect(outcome.outcome, ReminderBackgroundWorkOutcome.terminalFailure);
      expect(ambiguousRepository.claimCalls, 1);
      expect(
        await ambiguousRepository.getCheckInRecord(
          localDateKey: '2026-12-06',
          windowId: 'morning_overview',
        ),
        isNotNull,
      );
    },
  );

  test('a retry uses fresh timezone state', () async {
    final _FailingLookupRepository changingRepository =
        _FailingLookupRepository(database)..failuresRemaining = 1;
    await changingRepository.setRemindersEnabled(true);
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final _MutableTimezoneResolver timezoneResolver = _MutableTimezoneResolver(
      _FixedTimezone(localNow: DateTime(2026, 12, 6, 9, 5)),
    );
    final ReminderBackgroundEvaluationWorker worker =
        ReminderBackgroundEvaluationWorker(
          openDependencies: () async => ReminderBackgroundWorkDependencies(
            coordinator: ReminderEvaluationCoordinator(
              reminderRepository: changingRepository,
              taskRepository: taskRepository,
              clock: clock,
              timezoneResolver: timezoneResolver,
            ),
            attemptStore: attemptStore,
            notificationDeliveryService: _deliveryService(
              repository: changingRepository,
              coordinator: _coordinator(
                repository: changingRepository,
                clock: clock,
                tasks: taskRepository,
              ),
              clock: clock,
            ),
            notificationService: _notificationService(),
            clock: clock,
            reconcile: (_) async {},
            close: () async {},
          ),
        );

    expect(
      (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.retryableFailure,
    );

    timezoneResolver.snapshot = _FixedTimezone(
      localNow: DateTime(2026, 12, 7, 9, 5),
    );
    expect(
      (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.succeeded,
    );
    expect(
      await database.select(database.reminderCheckInRecords).get(),
      isEmpty,
    );
  });

  test('a retry reloads changed reminder preferences', () async {
    final _FailingLookupRepository changingRepository =
        _FailingLookupRepository(database)..failuresRemaining = 1;
    await changingRepository.setRemindersEnabled(true);
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final ReminderBackgroundEvaluationWorker worker = _worker(
      repository: changingRepository,
      attemptStore: attemptStore,
      clock: clock,
      taskRepository: taskRepository,
    );

    expect(
      (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.retryableFailure,
    );
    await changingRepository.setRemindersEnabled(false);
    expect(
      (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.succeeded,
    );
    expect(
      await database.select(database.reminderCheckInRecords).get(),
      isEmpty,
    );
  });

  test('a retry reloads the current task snapshot', () async {
    final _FailingLookupRepository changingRepository =
        _FailingLookupRepository(database)..failuresRemaining = 1;
    await changingRepository.setRemindersEnabled(true);
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final ReminderBackgroundEvaluationWorker worker = _worker(
      repository: changingRepository,
      attemptStore: attemptStore,
      clock: clock,
      taskRepository: taskRepository,
    );

    expect(
      (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.retryableFailure,
    );
    await taskRepository.create(
      TaskDraft(
        title: 'Added between attempts',
        plannedDate: DateTime(2026, 12, 6),
      ),
    );
    expect(
      (await worker.run(_input('2026-12-06', 'morning_overview'))).outcome,
      ReminderBackgroundWorkOutcome.succeeded,
    );

    final ReminderCheckInRecord? record = await changingRepository
        .getCheckInRecord(
          localDateKey: '2026-12-06',
          windowId: 'morning_overview',
        );
    expect(record?.decisionCode, ReminderDecisionReason.eligible);
  });

  test('unresolved failure without a safe deadline is terminal', () async {
    final _FixedClock clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 5));
    final ReminderBackgroundEvaluationWorker worker =
        ReminderBackgroundEvaluationWorker(
          openDependencies: () async => ReminderBackgroundWorkDependencies(
            coordinator: ReminderEvaluationCoordinator(
              reminderRepository: repository,
              taskRepository: taskRepository,
              clock: clock,
              timezoneResolver: _FailingTimezoneResolver(),
            ),
            attemptStore: attemptStore,
            notificationDeliveryService: _deliveryService(
              repository: repository,
              coordinator: ReminderEvaluationCoordinator(
                reminderRepository: repository,
                taskRepository: taskRepository,
                clock: clock,
                timezoneResolver: _FailingTimezoneResolver(),
              ),
              clock: clock,
            ),
            notificationService: _notificationService(),
            clock: clock,
            reconcile: (_) async {},
            close: () async {},
          ),
        );

    final ReminderBackgroundWorkResult outcome = await worker.run(
      _input('2026-12-06', 'morning_overview'),
    );

    expect(outcome.outcome, ReminderBackgroundWorkOutcome.terminalFailure);
  });
}

ReminderBackgroundEvaluationWorker _worker({
  required DriftReminderRepository repository,
  required DriftReminderWorkAttemptStore attemptStore,
  required ReminderEvaluationClock clock,
  required FakeTaskRepository taskRepository,
  Future<void> Function(String runningUniqueName)? reconcile,
  FakeReminderNotificationAdapter? adapter,
  ReminderExecutionDiagnosticStore? diagnosticStore,
  DateTime Function()? nowUtc,
  String Function()? executionIdFactory,
  DateTime? localNow,
}) {
  final ReminderEvaluationCoordinator coordinator = _coordinator(
    repository: repository,
    clock: clock,
    tasks: taskRepository,
    localNow: localNow,
  );
  return ReminderBackgroundEvaluationWorker(
    openDependencies: () async => ReminderBackgroundWorkDependencies(
      coordinator: coordinator,
      attemptStore: attemptStore,
      notificationDeliveryService: _deliveryService(
        repository: repository,
        coordinator: coordinator,
        clock: clock,
        attemptStore: attemptStore,
        adapter: adapter,
      ),
      notificationService: _notificationService(adapter: adapter),
      clock: clock,
      reconcile: reconcile ?? (_) async {},
      close: () async {},
      diagnosticStore: diagnosticStore,
    ),
    nowUtc: nowUtc,
    executionIdFactory: executionIdFactory,
  );
}

ReminderNotificationDeliveryService _deliveryService({
  required DriftReminderRepository repository,
  required ReminderEvaluationCoordinator coordinator,
  required ReminderEvaluationClock clock,
  DriftReminderWorkAttemptStore? attemptStore,
  FakeReminderNotificationAdapter? adapter,
}) => ReminderNotificationDeliveryService(
  reminderRepository: repository,
  coordinator: coordinator,
  notificationService: _notificationService(adapter: adapter),
  clock: clock,
  attemptStore: attemptStore,
);

ReminderNotificationService _notificationService({
  FakeReminderNotificationAdapter? adapter,
}) => ReminderNotificationService(
  adapter ??
      FakeReminderNotificationAdapter(
        capability: const ReminderNotificationCapability(
          isSupported: true,
          permission: ReminderNotificationPermission.granted,
          appNotifications: ReminderNotificationAvailability.enabled,
          checkInChannel: ReminderNotificationAvailability.enabled,
        ),
      ),
);

ReminderEvaluationCoordinator _coordinator({
  required DriftReminderRepository repository,
  required ReminderEvaluationClock clock,
  required FakeTaskRepository tasks,
  DateTime? localNow,
}) => ReminderEvaluationCoordinator(
  reminderRepository: repository,
  taskRepository: tasks,
  clock: clock,
  timezoneResolver: _FixedTimezoneResolver(
    _FixedTimezone(localNow: localNow ?? DateTime(2026, 12, 6, 9, 5)),
  ),
);

Map<String, dynamic> _input(
  String localDateKey,
  String windowId, {
  int? catchUpUntilUtcMs,
  DateTime? scheduledStartUtc,
}) {
  final DateTime start =
      scheduledStartUtc ?? DateTime.parse('${localDateKey}T09:00:00Z');
  return <String, dynamic>{
    'localDateKey': localDateKey,
    'windowId': windowId,
    'scheduledStartUtcMs': start.millisecondsSinceEpoch,
    'originalExpiryUtcMs': start
        .add(const Duration(minutes: 15))
        .millisecondsSinceEpoch,
    if (catchUpUntilUtcMs != null) 'catchUpUntilUtcMs': catchUpUntilUtcMs,
  };
}

class _FixedClock implements ReminderEvaluationClock {
  _FixedClock(this.value);

  final DateTime value;

  @override
  DateTime now() => value;
}

class _SequenceClock implements ReminderEvaluationClock {
  _SequenceClock(this.values);

  final List<DateTime> values;
  int _index = 0;

  @override
  DateTime now() {
    if (_index < values.length) {
      return values[_index++];
    }
    return values.last;
  }
}

class _FixedTimezoneResolver implements IanaTimezoneResolver {
  _FixedTimezoneResolver(this.snapshot);

  final IanaReminderTimezoneSnapshot snapshot;

  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async => snapshot;
}

class _MutableTimezoneResolver implements IanaTimezoneResolver {
  _MutableTimezoneResolver(this.snapshot);

  IanaReminderTimezoneSnapshot snapshot;

  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async => snapshot;
}

class _FixedTimezone implements IanaReminderTimezoneSnapshot {
  _FixedTimezone({required this.localNow});

  final DateTime localNow;

  @override
  String get identifier => 'Etc/UTC';

  @override
  DateTime localDateTimeAt(DateTime instant) => localNow;

  @override
  DateTime resolveLocalStart({
    required DateTime civilDate,
    required int minuteOfDay,
  }) => DateTime.utc(
    civilDate.year,
    civilDate.month,
    civilDate.day,
    minuteOfDay ~/ 60,
    minuteOfDay % 60,
  );
}

class _FailingTimezoneResolver implements IanaTimezoneResolver {
  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async {
    throw StateError('timezone unavailable');
  }
}

class _FailingLookupRepository extends DriftReminderRepository {
  _FailingLookupRepository(super.database);

  int failuresRemaining = 0;

  @override
  Future<ReminderCheckInRecord?> getCheckInRecord({
    required String localDateKey,
    required String windowId,
  }) async {
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw StateError('temporary ledger lookup failure');
    }
    return super.getCheckInRecord(
      localDateKey: localDateKey,
      windowId: windowId,
    );
  }
}

class _CommitThenThrowRepository extends DriftReminderRepository {
  _CommitThenThrowRepository(super.database);

  int claimCalls = 0;

  @override
  Future<ReminderDecisionPersistenceResult> claimAndRecordDecision({
    required String localDateKey,
    required String windowId,
    required int windowMinuteOfDay,
    required int evaluatedAtUtcMs,
    int? opportunityExpiryUtcMs,
    int? catchUpUntilUtcMs,
    required ReminderDecisionReason decisionCode,
  }) async {
    claimCalls++;
    await super.claimAndRecordDecision(
      localDateKey: localDateKey,
      windowId: windowId,
      windowMinuteOfDay: windowMinuteOfDay,
      evaluatedAtUtcMs: evaluatedAtUtcMs,
      opportunityExpiryUtcMs: opportunityExpiryUtcMs,
      catchUpUntilUtcMs: catchUpUntilUtcMs,
      decisionCode: decisionCode,
    );
    throw StateError('commit response was lost');
  }
}

class _FailingAttemptStore implements ReminderWorkAttemptStore {
  @override
  Future<ReminderOpportunityState?> getOpportunityState({
    required String localDateKey,
    required String windowId,
  }) async => null;

  @override
  Future<ReminderWorkAttemptTarget> prepareTarget({
    required String localDateKey,
    required String windowId,
    required int scheduledStartUtcMs,
    required int originalExpiryUtcMs,
    int? catchUpUntilUtcMs,
    required int nowUtcMs,
  }) async => throw StateError('attempt preparation failed');

  @override
  Future<ReminderWorkAttemptReservation> reserveExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  }) async => throw StateError('attempt reservation could not be persisted');

  @override
  Future<void> setOpportunityState({
    required ReminderWorkAttemptTarget target,
    required ReminderOpportunityState state,
    required int nowUtcMs,
    String? coalescedIntoWindowId,
  }) async {}

  @override
  Future<void> finishExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  }) async {}
}

class _DisableAfterReserveStore extends DriftReminderWorkAttemptStore {
  _DisableAfterReserveStore(super.database, this.repository);

  final DriftReminderRepository repository;

  @override
  Future<ReminderWorkAttemptReservation> reserveExecution({
    required ReminderWorkAttemptTarget target,
    required int nowUtcMs,
  }) async {
    final ReminderWorkAttemptReservation reservation = await super
        .reserveExecution(target: target, nowUtcMs: nowUtcMs);
    await repository.setRemindersEnabled(false);
    return reservation;
  }
}
