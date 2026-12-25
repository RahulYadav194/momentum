import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart'
    hide ReminderCheckInRecord, Task, TaskHistoryEvent;
import 'package:momentum/core/database/tables/task_history_events.dart'
    show TaskHistoryEventType;
import 'package:momentum/features/reminders/application/reminder_evaluation_coordinator.dart';
import 'package:momentum/features/reminders/application/reminder_execution_diagnostics.dart';
import 'package:momentum/features/reminders/application/reminder_notification_content.dart';
import 'package:momentum/features/reminders/application/reminder_notification_delivery_service.dart';
import 'package:momentum/features/reminders/data/drift_reminder_repository.dart';
import 'package:momentum/features/reminders/data/reminder_notification_service.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_record.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';
import 'package:momentum/features/reminders/domain/reminder_notification_capability.dart';
import 'package:momentum/features/tasks/domain/task.dart';
import 'package:momentum/features/tasks/domain/task_history_event.dart';

import '../../helpers/fake_reminder_notification_adapter.dart';
import '../../helpers/fake_task_repository.dart';

void main() {
  const String dateKey = '2026-12-06';
  const String windowId = 'morning_overview';
  final int evaluatedAt = DateTime.utc(
    2026,
    12,
    6,
    9,
    5,
  ).millisecondsSinceEpoch;

  late AppDatabase database;
  late DriftReminderRepository repository;
  late FakeTaskRepository taskRepository;
  late _FixedClock clock;
  late _FixedTimezone timezone;
  late FakeReminderNotificationAdapter adapter;
  late ReminderNotificationDeliveryService service;

  ReminderNotificationDeliveryService buildService({
    ReminderNotificationContentProvider? contentProvider,
  }) {
    final ReminderEvaluationCoordinator coordinator =
        ReminderEvaluationCoordinator(
          reminderRepository: repository,
          taskRepository: taskRepository,
          clock: clock,
          timezoneResolver: _FixedTimezoneResolver(timezone),
        );
    return ReminderNotificationDeliveryService(
      reminderRepository: repository,
      coordinator: coordinator,
      notificationService: ReminderNotificationService(adapter),
      clock: clock,
      contentProvider: contentProvider,
    );
  }

  Future<ReminderCheckInRecord?> getRecord() =>
      repository.getCheckInRecord(localDateKey: dateKey, windowId: windowId);

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftReminderRepository(database);
    taskRepository = FakeTaskRepository(tasks: <Task>[_pendingTask()]);
    clock = _FixedClock(DateTime.utc(2026, 12, 6, 9, 6));
    timezone = _FixedTimezone(DateTime(2026, 12, 6, 9, 6));
    adapter = FakeReminderNotificationAdapter();
    service = buildService();
  });

  tearDown(() async {
    taskRepository.dispose();
    await database.close();
  });

  Future<void> seedEligible() async {
    await repository.setRemindersEnabled(true);
    await repository.claimAndRecordDecision(
      localDateKey: dateKey,
      windowId: windowId,
      windowMinuteOfDay: 540,
      evaluatedAtUtcMs: evaluatedAt,
      opportunityExpiryUtcMs: DateTime.utc(
        2026,
        12,
        6,
        9,
        15,
      ).millisecondsSinceEpoch,
      decisionCode: ReminderDecisionReason.eligible,
    );
  }

  test('claims and submits one persisted eligible decision', () async {
    await seedEligible();

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );
    final duplicateOutcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
    expect(duplicateOutcome, ReminderNotificationDeliveryOutcome.notEligible);
    expect(adapter.showCalls, 1);
    final record = await getRecord();
    expect(record?.state, ReminderCheckInState.acceptedByPlatform);
    expect(record?.attemptCount, 1);
    expect(record?.platformAcceptedAtUtcMs, clock.now().millisecondsSinceEpoch);
  });

  test(
    'diagnostics correlate content and platform acceptance without content text',
    () async {
      await seedEligible();
      final _MemoryDiagnosticStore diagnosticStore = _MemoryDiagnosticStore();
      final ReminderExecutionDiagnosticSession diagnostics = _diagnostics(
        diagnosticStore,
        localDateKey: dateKey,
        windowId: windowId,
      );

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
        diagnostics: diagnostics,
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
      expect(
        diagnosticStore.events.map((event) => event.type),
        containsAll(<ReminderExecutionDiagnosticType>[
          ReminderExecutionDiagnosticType.deliveryStarted,
          ReminderExecutionDiagnosticType.notificationContentSelected,
          ReminderExecutionDiagnosticType.platformSubmissionStarted,
          ReminderExecutionDiagnosticType.platformAccepted,
        ]),
      );
      final ReminderExecutionDiagnosticEvent content = diagnosticStore.events
          .firstWhere(
            (ReminderExecutionDiagnosticEvent event) =>
                event.type ==
                ReminderExecutionDiagnosticType.notificationContentSelected,
          );
      expect(content.contentProviderId, 'rule_based_v2');
      expect(content.contentCategory, 'taskCount');
      expect(content.eligiblePendingTaskCount, 1);
      expect(
        diagnosticStore.events.every(
          (ReminderExecutionDiagnosticEvent event) =>
              event.executionId == 'delivery-test' &&
              event.opportunityKey == 'momentum.reminder.$dateKey.$windowId',
        ),
        isTrue,
      );
      expect(
        diagnosticStore.events
            .map((ReminderExecutionDiagnosticEvent event) => event.toJson())
            .toString(),
        isNot(contains('Private task title')),
      );
    },
  );

  test(
    'records platform submission failure without claiming acceptance',
    () async {
      await seedEligible();
      adapter.showError = StateError('platform response lost');
      final _MemoryDiagnosticStore diagnosticStore = _MemoryDiagnosticStore();

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
        diagnostics: _diagnostics(
          diagnosticStore,
          localDateKey: dateKey,
          windowId: windowId,
        ),
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.outcomeUnknown);
      expect(
        diagnosticStore.events.map((event) => event.type),
        contains(ReminderExecutionDiagnosticType.platformFailed),
      );
      expect(
        diagnosticStore.events.map((event) => event.type),
        isNot(contains(ReminderExecutionDiagnosticType.platformAccepted)),
      );
    },
  );

  test('diagnostic persistence failure does not block delivery', () async {
    await seedEligible();
    final _MemoryDiagnosticStore diagnosticStore = _MemoryDiagnosticStore()
      ..failWrites = true;

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
      diagnostics: _diagnostics(
        diagnosticStore,
        localDateKey: dateKey,
        windowId: windowId,
      ),
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
    expect(adapter.showCalls, 1);
  });

  test('does not deliver when the ledger has no decision', () async {
    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.noRecord);
    expect(adapter.showCalls, 0);
  });

  test('concurrent callers can invoke the platform only once', () async {
    await seedEligible();
    final Completer<void> showStarted = Completer<void>();
    final Completer<void> allowShowToFinish = Completer<void>();
    adapter.onShow = () {
      showStarted.complete();
      return allowShowToFinish.future;
    };

    final Future<ReminderNotificationDeliveryOutcome> first = service
        .deliverPersisted(localDateKey: dateKey, windowId: windowId);
    await showStarted.future;
    final second = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );
    allowShowToFinish.complete();
    final firstOutcome = await first;

    expect(
      firstOutcome,
      ReminderNotificationDeliveryOutcome.acceptedByPlatform,
    );
    expect(second, ReminderNotificationDeliveryOutcome.notEligible);
    expect(adapter.showCalls, 1);
    expect((await getRecord())?.attemptCount, 1);
  });

  test(
    'submitting records from an interrupted process are not resent',
    () async {
      await seedEligible();
      await repository.claimDeliveryAttempt(
        localDateKey: dateKey,
        windowId: windowId,
        attemptedAtUtcMs: clock.now().millisecondsSinceEpoch,
      );

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.notEligible);
      expect(adapter.showCalls, 0);
      expect((await getRecord())?.state, ReminderCheckInState.submitting);
    },
  );

  test('unknown outcomes are never resent', () async {
    await seedEligible();
    await repository.recordAttempt(
      localDateKey: dateKey,
      windowId: windowId,
      attemptedAtUtcMs: clock.now().millisecondsSinceEpoch,
    );
    await repository.recordAttemptFailure(
      localDateKey: dateKey,
      windowId: windowId,
      errorCode: 'platform_outcome_unknown',
      outcomeUnknown: true,
    );

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.notEligible);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.state, ReminderCheckInState.unknown);
  });

  test('globally disabled reminders suppress delivery', () async {
    await seedEligible();
    await repository.setRemindersEnabled(false);

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.lastErrorCode, 'reminders_disabled');
  });

  test('a disabled individual window suppresses delivery', () async {
    await seedEligible();
    await repository.updateWindowPreference(windowId: windowId, enabled: false);

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.lastErrorCode, 'window_disabled');
  });

  test('expired opportunities become terminal and are not delivered', () async {
    await seedEligible();
    clock.value = DateTime.utc(2026, 12, 6, 9, 15);

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.expired);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.state, ReminderCheckInState.expired);
  });

  test('timezone changes cannot extend the persisted UTC expiry', () async {
    await seedEligible();
    clock.value = DateTime.utc(2026, 12, 6, 9, 16);

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.expired);
    expect(adapter.showCalls, 0);
    expect(
      (await getRecord())?.opportunityExpiryUtcMs,
      DateTime.utc(2026, 12, 6, 9, 15).millisecondsSinceEpoch,
    );
  });

  test(
    'an expiry reached at the atomic claim prevents platform submission',
    () async {
      await seedEligible();
      final _SequenceClock sequenceClock = _SequenceClock(<DateTime>[
        DateTime.utc(2026, 12, 6, 9, 14, 59),
        DateTime.utc(2026, 12, 6, 9, 14, 59),
        DateTime.utc(2026, 12, 6, 9, 15),
        DateTime.utc(2026, 12, 6, 9, 15),
      ]);
      final ReminderEvaluationCoordinator coordinator =
          ReminderEvaluationCoordinator(
            reminderRepository: repository,
            taskRepository: taskRepository,
            clock: sequenceClock,
            timezoneResolver: _FixedTimezoneResolver(timezone),
          );
      final ReminderNotificationDeliveryService racingService =
          ReminderNotificationDeliveryService(
            reminderRepository: repository,
            coordinator: coordinator,
            notificationService: ReminderNotificationService(adapter),
            clock: sequenceClock,
          );

      final outcome = await racingService.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.expired);
      expect(adapter.showCalls, 0);
      expect((await getRecord())?.state, ReminderCheckInState.expired);
    },
  );

  test(
    'expiry after claim but before API call becomes terminal without sending',
    () async {
      await seedEligible();
      final _SequenceClock sequenceClock = _SequenceClock(<DateTime>[
        DateTime.utc(2026, 12, 6, 9, 14, 59),
        DateTime.utc(2026, 12, 6, 9, 14, 59),
        DateTime.utc(2026, 12, 6, 9, 14, 59),
        DateTime.utc(2026, 12, 6, 9, 15),
      ]);
      final ReminderEvaluationCoordinator coordinator =
          ReminderEvaluationCoordinator(
            reminderRepository: repository,
            taskRepository: taskRepository,
            clock: sequenceClock,
            timezoneResolver: _FixedTimezoneResolver(timezone),
          );
      final ReminderNotificationDeliveryService racingService =
          ReminderNotificationDeliveryService(
            reminderRepository: repository,
            coordinator: coordinator,
            notificationService: ReminderNotificationService(adapter),
            clock: sequenceClock,
          );

      final outcome = await racingService.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.expired);
      expect(adapter.showCalls, 0);
      final record = await getRecord();
      expect(record?.state, ReminderCheckInState.failed);
      expect(record?.lastErrorCode, 'opportunity_expired_before_platform');
      expect(record?.attemptCount, 1);
    },
  );

  test(
    'legacy rows without a durable expiry are terminally suppressed',
    () async {
      await repository.setRemindersEnabled(true);
      await repository.claimAndRecordDecision(
        localDateKey: dateKey,
        windowId: windowId,
        windowMinuteOfDay: 540,
        evaluatedAtUtcMs: evaluatedAt,
        decisionCode: ReminderDecisionReason.eligible,
      );

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
      expect(adapter.showCalls, 0);
      expect(
        (await getRecord())?.lastErrorCode,
        'opportunity_expiry_unavailable',
      );
    },
  );

  test('quiet hours suppress delivery using current preferences', () async {
    await seedEligible();
    await repository.setQuietHours(
      enabled: true,
      startMinute: 540,
      endMinute: 600,
    );

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.lastErrorCode, 'quiet_hours');
  });

  test('quiet hours enabled during preflight suppress submission', () async {
    await seedEligible();
    adapter.onCapabilityRead = () => repository.setQuietHours(
      enabled: true,
      startMinute: 540,
      endMinute: 600,
    );

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.lastErrorCode, 'quiet_hours');
  });

  test('no currently eligible task suppresses delivery', () async {
    await seedEligible();
    taskRepository.dispose();
    taskRepository = FakeTaskRepository();
    service = buildService();

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.lastErrorCode, 'no_pending_tasks');
  });

  test('uses fresh task context from final delivery revalidation', () async {
    await seedEligible();
    adapter.onCapabilityRead = () async {
      taskRepository.replaceTasks(<Task>[
        _pendingTask(id: 'first'),
        _pendingTask(id: 'second'),
      ]);
    };

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
    expect(
      adapter.lastBody,
      '2 tasks planned for today. Choose a first focus.',
    );
    expect(adapter.showCalls, 1);
  });

  test(
    'completion-history lookup failure uses neutral contextual content',
    () async {
      await repository.setRemindersEnabled(true);
      await repository.claimAndRecordDecision(
        localDateKey: dateKey,
        windowId: 'afternoon_progress',
        windowMinuteOfDay: 840,
        evaluatedAtUtcMs: DateTime.utc(
          2026,
          12,
          6,
          14,
          5,
        ).millisecondsSinceEpoch,
        opportunityExpiryUtcMs: DateTime.utc(
          2026,
          12,
          6,
          14,
          15,
        ).millisecondsSinceEpoch,
        decisionCode: ReminderDecisionReason.eligible,
      );
      clock.value = DateTime.utc(2026, 12, 6, 14, 6);
      timezone.localNow = DateTime(2026, 12, 6, 14, 6);
      taskRepository.dispose();
      taskRepository = _HistoryUnavailableTaskRepository(
        tasks: <Task>[_pendingTask()],
      );
      service = buildService();

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: 'afternoon_progress',
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
      expect(
        adapter.lastBody,
        'A quick progress check: 1 eligible pending task remains. '
        'Choose one next step.',
      );
      expect(adapter.showCalls, 1);
    },
  );

  test(
    'delivery counts distinct completed-today tasks from current history state',
    () async {
      await repository.setRemindersEnabled(true);
      await repository.claimAndRecordDecision(
        localDateKey: dateKey,
        windowId: 'afternoon_progress',
        windowMinuteOfDay: 840,
        evaluatedAtUtcMs: DateTime.utc(
          2026,
          12,
          6,
          14,
          5,
        ).millisecondsSinceEpoch,
        opportunityExpiryUtcMs: DateTime.utc(
          2026,
          12,
          6,
          14,
          15,
        ).millisecondsSinceEpoch,
        decisionCode: ReminderDecisionReason.eligible,
      );
      clock.value = DateTime.utc(2026, 12, 6, 14, 6);
      timezone.localNow = DateTime(2026, 12, 6, 14, 6);
      taskRepository.dispose();
      taskRepository = FakeTaskRepository(
        tasks: <Task>[
          _pendingTask(id: 'open'),
          _pendingTask(id: 'completed-current', status: TaskStatus.completed),
          _pendingTask(id: 'reopened-current'),
          _pendingTask(id: 'recompleted-current', status: TaskStatus.completed),
          _pendingTask(
            id: 'archived-current',
            status: TaskStatus.completed,
            archivedAt: DateTime(2026, 12, 6, 13),
          ),
          _pendingTask(id: 'old-completion', status: TaskStatus.completed),
        ],
        history: <TaskHistoryEvent>[
          _historyEvent(
            'completed-current',
            TaskHistoryEventType.completed,
            10,
          ),
          _historyEvent('reopened-current', TaskHistoryEventType.completed, 10),
          _historyEvent('reopened-current', TaskHistoryEventType.reopened, 11),
          _historyEvent(
            'recompleted-current',
            TaskHistoryEventType.completed,
            9,
          ),
          _historyEvent(
            'recompleted-current',
            TaskHistoryEventType.reopened,
            10,
          ),
          _historyEvent(
            'recompleted-current',
            TaskHistoryEventType.completed,
            11,
          ),
          _historyEvent('archived-current', TaskHistoryEventType.completed, 10),
        ],
      );
      service = buildService();

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: 'afternoon_progress',
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
      expect(
        adapter.lastBody,
        'You completed 3 tasks today. 2 eligible pending tasks remain.',
      );
    },
  );

  test(
    'task identifiers and private details never reach content or diagnostics',
    () async {
      await seedEligible();
      taskRepository.replaceTasks(<Task>[
        _pendingTask(id: 'sensitive-task-id', goalId: 'sensitive-goal-name'),
      ]);
      final _MemoryDiagnosticStore diagnosticStore = _MemoryDiagnosticStore();

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
        diagnostics: _diagnostics(
          diagnosticStore,
          localDateKey: dateKey,
          windowId: windowId,
        ),
      );

      final String platformContent = '${adapter.lastTitle} ${adapter.lastBody}';
      final String diagnosticContent = diagnosticStore.events
          .map((ReminderExecutionDiagnosticEvent event) => event.toJson())
          .toString();
      for (final String sensitiveValue in <String>[
        'sensitive-task-id',
        'sensitive-goal-name',
        'Private task title',
        'Private task description',
      ]) {
        expect(platformContent, isNot(contains(sensitiveValue)));
        expect(diagnosticContent, isNot(contains(sensitiveValue)));
      }
      expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
    },
  );

  test('zero tasks at final validation suppresses delivery', () async {
    await seedEligible();
    adapter.onCapabilityRead = () async {
      taskRepository.replaceTasks(<Task>[
        _pendingTask(
          id: 'completed-at-preflight',
          status: TaskStatus.completed,
        ),
      ]);
    };

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.lastErrorCode, 'no_pending_tasks');
  });

  test(
    'provider failure uses deterministic content and still delivers',
    () async {
      await seedEligible();
      service = buildService(contentProvider: _FailingContentProvider());

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
      expect(
        adapter.lastBody,
        '1 task planned for today. Choose a first focus.',
      );
      expect(adapter.showCalls, 1);
    },
  );

  test('completed archived and soft-deleted tasks do not qualify', () async {
    await seedEligible();
    taskRepository.dispose();
    taskRepository = FakeTaskRepository(
      tasks: <Task>[
        _pendingTask(id: 'completed', status: TaskStatus.completed),
        _pendingTask(id: 'archived', archivedAt: DateTime(2026, 1, 1)),
        _pendingTask(id: 'deleted', deletedAt: DateTime(2026, 1, 1)),
      ],
    );
    service = buildService();

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
    expect(adapter.showCalls, 0);
    expect((await getRecord())?.lastErrorCode, 'no_pending_tasks');
  });

  for (final (String reason, ReminderNotificationCapability capability)
      in <(String, ReminderNotificationCapability)>[
        (
          'permission revoked',
          const ReminderNotificationCapability(
            isSupported: true,
            permission: ReminderNotificationPermission.denied,
            appNotifications: ReminderNotificationAvailability.enabled,
            checkInChannel: ReminderNotificationAvailability.enabled,
          ),
        ),
        (
          'app notifications disabled',
          const ReminderNotificationCapability(
            isSupported: true,
            permission: ReminderNotificationPermission.granted,
            appNotifications: ReminderNotificationAvailability.disabled,
            checkInChannel: ReminderNotificationAvailability.enabled,
          ),
        ),
        (
          'channel disabled',
          const ReminderNotificationCapability(
            isSupported: true,
            permission: ReminderNotificationPermission.granted,
            appNotifications: ReminderNotificationAvailability.enabled,
            checkInChannel: ReminderNotificationAvailability.disabled,
          ),
        ),
      ]) {
    test('$reason prevents the platform call', () async {
      await seedEligible();
      adapter.capability = capability;

      final outcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
      );

      expect(outcome, ReminderNotificationDeliveryOutcome.blocked);
      expect(adapter.showCalls, 0);
      expect((await getRecord())?.state, ReminderCheckInState.failed);
    });
  }

  test(
    'ambiguous platform exception is recorded unknown and never retried',
    () async {
      await seedEligible();
      adapter.showError = StateError('platform response lost');

      final firstOutcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
      );
      final secondOutcome = await service.deliverPersisted(
        localDateKey: dateKey,
        windowId: windowId,
      );

      expect(firstOutcome, ReminderNotificationDeliveryOutcome.outcomeUnknown);
      expect(secondOutcome, ReminderNotificationDeliveryOutcome.notEligible);
      expect(adapter.showCalls, 1);
      final record = await getRecord();
      expect(record?.state, ReminderCheckInState.unknown);
      expect(record?.lastErrorCode, 'platform_outcome_unknown');
    },
  );

  test('notification includes count without exposing task details', () async {
    await seedEligible();

    final outcome = await service.deliverPersisted(
      localDateKey: dateKey,
      windowId: windowId,
    );

    expect(outcome, ReminderNotificationDeliveryOutcome.acceptedByPlatform);
    expect(adapter.lastTitle, 'A quick Momentum check-in');
    expect(adapter.lastBody, '1 task planned for today. Choose a first focus.');
    expect(adapter.lastTitle, isNot(contains('Private task title')));
    expect(adapter.lastBody, isNot(contains('Private goal name')));
    expect(
      adapter.lastNotificationId,
      ReminderNotificationDeliveryService.notificationIdFor(dateKey, windowId),
    );
    expect(
      ReminderNotificationDeliveryService.notificationIdFor(dateKey, windowId),
      ReminderNotificationDeliveryService.notificationIdFor(dateKey, windowId),
    );
  });
}

ReminderExecutionDiagnosticSession _diagnostics(
  ReminderExecutionDiagnosticStore store, {
  required String localDateKey,
  required String windowId,
}) => ReminderExecutionDiagnosticSession(
  store: store,
  executionId: 'delivery-test',
  localDateKey: localDateKey,
  windowId: windowId,
  scheduledStartUtcMs: DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch,
  originalExpiryUtcMs: DateTime.utc(2026, 12, 6, 9, 15).millisecondsSinceEpoch,
  nowUtc: () => DateTime.utc(2026, 12, 6, 9, 6),
);

class _MemoryDiagnosticStore implements ReminderExecutionDiagnosticStore {
  final List<ReminderExecutionDiagnosticEvent> events =
      <ReminderExecutionDiagnosticEvent>[];
  bool failWrites = false;

  @override
  Future<void> record(ReminderExecutionDiagnosticEvent event) async {
    if (failWrites) throw StateError('diagnostics unavailable');
    events.add(event);
  }

  @override
  Future<List<ReminderExecutionDiagnosticEvent>> getForOpportunity({
    required String localDateKey,
    required String windowId,
    int limit = 100,
  }) async => events
      .where(
        (ReminderExecutionDiagnosticEvent event) =>
            event.localDateKey == localDateKey && event.windowId == windowId,
      )
      .take(limit)
      .toList();
}

class _FailingContentProvider implements ReminderNotificationContentProvider {
  @override
  Future<ReminderNotificationContent> createContent(
    ReminderNotificationContext context,
  ) async {
    throw StateError('content unavailable');
  }
}

Task _pendingTask({
  String id = 'private-task',
  TaskStatus status = TaskStatus.pending,
  TaskPriority priority = TaskPriority.medium,
  String? goalId,
  DateTime? archivedAt,
  DateTime? deletedAt,
}) => Task(
  id: id,
  title: 'Private task title',
  description: 'Private task description',
  status: status,
  priority: priority,
  plannedDate: DateTime(2026, 12, 6),
  goalId: goalId,
  archivedAt: archivedAt,
  deletedAt: deletedAt,
  completedAt: status == TaskStatus.completed ? DateTime(2026, 1, 1) : null,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

class _HistoryUnavailableTaskRepository extends FakeTaskRepository {
  _HistoryUnavailableTaskRepository({required super.tasks});

  @override
  Future<int> countCompletedTasksBetween({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) async {
    throw StateError('task history unavailable');
  }
}

TaskHistoryEvent _historyEvent(
  String taskId,
  TaskHistoryEventType eventType,
  int hour,
) => TaskHistoryEvent(
  id: '$taskId-${eventType.name}-$hour',
  taskId: taskId,
  eventType: eventType,
  occurredAt: DateTime(2026, 12, 6, hour),
);

class _FixedClock implements ReminderEvaluationClock {
  _FixedClock(this.value);

  DateTime value;

  @override
  DateTime now() => value;
}

class _SequenceClock implements ReminderEvaluationClock {
  _SequenceClock(this.values);

  final List<DateTime> values;
  int _index = 0;

  @override
  DateTime now() {
    if (_index >= values.length) {
      return values.last;
    }
    return values[_index++];
  }
}

class _FixedTimezoneResolver implements IanaTimezoneResolver {
  const _FixedTimezoneResolver(this.snapshot);

  final _FixedTimezone snapshot;

  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async => snapshot;
}

class _FixedTimezone implements IanaReminderTimezoneSnapshot {
  _FixedTimezone(this.localNow);

  DateTime localNow;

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
