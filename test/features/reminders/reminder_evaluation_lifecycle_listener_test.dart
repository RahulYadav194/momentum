import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart' hide Task;
import 'package:momentum/features/reminders/application/reminder_evaluation_coordinator.dart';
import 'package:momentum/features/reminders/application/reminder_work_scheduler.dart';
import 'package:momentum/features/reminders/data/drift_reminder_repository.dart';
import 'package:momentum/features/reminders/data/reminder_notification_providers.dart';
import 'package:momentum/features/reminders/data/reminder_providers.dart';
import 'package:momentum/features/reminders/data/reminder_work_providers.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_record.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_window.dart';
import 'package:momentum/features/reminders/domain/reminder_decision.dart';
import 'package:momentum/features/reminders/domain/reminder_notification_capability.dart';
import 'package:momentum/features/reminders/domain/reminder_preferences.dart';
import 'package:momentum/features/reminders/presentation/reminder_evaluation_lifecycle_listener.dart';

import '../../helpers/fake_reminder_notification_adapter.dart';
import '../../helpers/fake_task_repository.dart';

void main() {
  late AppDatabase database;
  late DriftReminderRepository reminderRepository;
  late FakeTaskRepository taskRepository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    reminderRepository = DriftReminderRepository(database);
    taskRepository = FakeTaskRepository();
  });

  tearDown(() async {
    taskRepository.dispose();
    await database.close();
  });

  testWidgets('ambiguous persistence is reported once and not retried', (
    WidgetTester tester,
  ) async {
    final _CommitThenThrowReminderRepository repository =
        _CommitThenThrowReminderRepository(database);
    await repository.setRemindersEnabled(true);
    reminderRepository = repository;
    final ReminderEvaluationCoordinator coordinator = _createCoordinator(
      repository,
      taskRepository,
    );
    final List<FlutterErrorDetails> reported = <FlutterErrorDetails>[];
    final FlutterExceptionHandler? originalHandler = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = originalHandler);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reminderEvaluationCoordinatorProvider.overrideWithValue(coordinator),
          reminderRepositoryProvider.overrideWithValue(reminderRepository),
          reminderPreferencesProvider.overrideWith(
            (ref) => const Stream<ReminderPreferences>.empty(),
          ),
          reminderWindowPreferencesProvider.overrideWith(
            (ref) => const Stream<List<ReminderCheckInWindow>>.empty(),
          ),
          reminderWorkReconcilerProvider.overrideWithValue(
            const _NoopWorkReconciler(),
          ),
          reminderNotificationAdapterProvider.overrideWithValue(
            FakeReminderNotificationAdapter(),
          ),
          reminderEvaluationClockProvider.overrideWithValue(
            _FixedClock(DateTime.utc(2026, 12, 6, 9, 5)),
          ),
        ],
        child: const ReminderEvaluationLifecycleListener(
          child: SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(reported, hasLength(1));
    expect(
      reported.single.exception.toString(),
      contains('commit response was lost'),
    );
    expect(repository.claimCalls, 1);
    expect(
      await repository.getCheckInRecord(
        localDateKey: '2026-12-06',
        windowId: 'morning_overview',
      ),
      isNotNull,
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(reported, hasLength(1));
    expect(repository.claimCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ordinary duplicate results are not reported as errors', (
    WidgetTester tester,
  ) async {
    await reminderRepository.setRemindersEnabled(true);
    await reminderRepository.claimAndRecordDecision(
      localDateKey: '2026-12-06',
      windowId: 'morning_overview',
      windowMinuteOfDay: 540,
      evaluatedAtUtcMs: DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch,
      decisionCode: ReminderDecisionReason.noPendingTasks,
    );
    final ReminderEvaluationCoordinator coordinator = _createCoordinator(
      reminderRepository,
      taskRepository,
    );
    final List<FlutterErrorDetails> reported = <FlutterErrorDetails>[];
    final FlutterExceptionHandler? originalHandler = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = originalHandler);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reminderEvaluationCoordinatorProvider.overrideWithValue(coordinator),
          reminderRepositoryProvider.overrideWithValue(reminderRepository),
          reminderPreferencesProvider.overrideWith(
            (ref) => const Stream<ReminderPreferences>.empty(),
          ),
          reminderWindowPreferencesProvider.overrideWith(
            (ref) => const Stream<List<ReminderCheckInWindow>>.empty(),
          ),
          reminderWorkReconcilerProvider.overrideWithValue(
            const _NoopWorkReconciler(),
          ),
          reminderNotificationAdapterProvider.overrideWithValue(
            FakeReminderNotificationAdapter(),
          ),
          reminderEvaluationClockProvider.overrideWithValue(
            _FixedClock(DateTime.utc(2026, 12, 6, 9, 5)),
          ),
        ],
        child: const ReminderEvaluationLifecycleListener(
          child: SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(reported, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('refreshes notification capability when the app resumes', (
    WidgetTester tester,
  ) async {
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter();
    final ReminderEvaluationCoordinator coordinator = _createCoordinator(
      reminderRepository,
      taskRepository,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reminderEvaluationCoordinatorProvider.overrideWithValue(coordinator),
          reminderRepositoryProvider.overrideWithValue(reminderRepository),
          reminderPreferencesProvider.overrideWith(
            (ref) => const Stream<ReminderPreferences>.empty(),
          ),
          reminderWindowPreferencesProvider.overrideWith(
            (ref) => const Stream<List<ReminderCheckInWindow>>.empty(),
          ),
          reminderWorkReconcilerProvider.overrideWithValue(
            const _NoopWorkReconciler(),
          ),
          reminderNotificationAdapterProvider.overrideWithValue(adapter),
        ],
        child: const ReminderEvaluationLifecycleListener(
          child: SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(adapter.capabilityReads, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    adapter.capability = const ReminderNotificationCapability(
      isSupported: true,
      permission: ReminderNotificationPermission.denied,
      appNotifications: ReminderNotificationAvailability.disabled,
      checkInChannel: ReminderNotificationAvailability.enabled,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();

    expect(adapter.capabilityReads, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'reconciles background work on startup, preference changes, and resume',
    (WidgetTester tester) async {
      final StreamController<ReminderPreferences> preferences =
          StreamController<ReminderPreferences>.broadcast();
      final StreamController<List<ReminderCheckInWindow>> windows =
          StreamController<List<ReminderCheckInWindow>>.broadcast();
      final _RecordingWorkReconciler reconciler = _RecordingWorkReconciler();
      final ReminderEvaluationCoordinator coordinator = _createCoordinator(
        reminderRepository,
        taskRepository,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reminderEvaluationCoordinatorProvider.overrideWithValue(
              coordinator,
            ),
            reminderRepositoryProvider.overrideWithValue(reminderRepository),
            reminderPreferencesProvider.overrideWith(
              (ref) => preferences.stream,
            ),
            reminderWindowPreferencesProvider.overrideWith(
              (ref) => windows.stream,
            ),
            reminderWorkReconcilerProvider.overrideWithValue(reconciler),
            reminderNotificationAdapterProvider.overrideWithValue(
              FakeReminderNotificationAdapter(),
            ),
          ],
          child: const ReminderEvaluationLifecycleListener(
            child: SizedBox.shrink(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(reconciler.calls, 1);

      preferences.add(
        ReminderPreferences(
          remindersEnabled: false,
          quietHoursEnabled: true,
          quietHoursStartMinute: 1380,
          quietHoursEndMinute: 480,
          updatedAtUtcMs: 0,
        ),
      );
      windows.add(ReminderCheckInWindow.defaults);
      await tester.pump();

      final int startupCalls = reconciler.calls;
      preferences.add(
        ReminderPreferences(
          remindersEnabled: false,
          quietHoursEnabled: true,
          quietHoursStartMinute: 1380,
          quietHoursEndMinute: 480,
          updatedAtUtcMs: 1,
        ),
      );
      await tester.pump();
      expect(reconciler.calls, startupCalls + 1);

      final int preferenceCalls = reconciler.calls;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      expect(reconciler.calls, preferenceCalls + 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await preferences.close();
      await windows.close();
    },
  );
}

class _NoopWorkReconciler implements ReminderWorkReconciler {
  const _NoopWorkReconciler();

  @override
  Future<void> reconcile({String? runningUniqueName}) async {}
}

class _RecordingWorkReconciler implements ReminderWorkReconciler {
  int calls = 0;

  @override
  Future<void> reconcile({String? runningUniqueName}) async {
    calls++;
  }
}

ReminderEvaluationCoordinator _createCoordinator(
  DriftReminderRepository repository,
  FakeTaskRepository taskRepository,
) => ReminderEvaluationCoordinator(
  reminderRepository: repository,
  taskRepository: taskRepository,
  clock: _FixedClock(DateTime.utc(2026, 12, 6, 9, 5)),
  timezoneResolver: _FixedTimezoneResolver(
    _FixedTimezone(DateTime(2026, 12, 6, 9, 5)),
  ),
);

class _CommitThenThrowReminderRepository extends DriftReminderRepository {
  _CommitThenThrowReminderRepository(super.database);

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

class _FixedClock implements ReminderEvaluationClock {
  _FixedClock(this.value);

  final DateTime value;

  @override
  DateTime now() => value;
}

class _FixedTimezoneResolver implements IanaTimezoneResolver {
  _FixedTimezoneResolver(this.snapshot);

  final IanaReminderTimezoneSnapshot snapshot;

  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async => snapshot;
}

class _FixedTimezone implements IanaReminderTimezoneSnapshot {
  _FixedTimezone(this.localNow);

  final DateTime localNow;

  @override
  String get identifier => 'Europe/London';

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
