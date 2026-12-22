import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/database/app_database.dart';
import '../../tasks/data/drift_task_repository.dart';
import '../application/reminder_background_worker.dart';
import '../application/reminder_evaluation_coordinator.dart';
import '../application/reminder_execution_diagnostics.dart';
import '../application/reminder_notification_content.dart';
import '../application/reminder_notification_delivery_service.dart';
import '../application/reminder_notification_diagnostic_worker.dart';
import '../application/reminder_work_scheduler.dart';
import 'drift_reminder_execution_diagnostic_store.dart';
import 'drift_reminder_repository.dart';
import 'drift_reminder_work_attempt_store.dart';
import 'iana_timezone_resolver.dart';
import 'reminder_notification_adapter.dart';
import 'reminder_notification_service.dart';
import 'workmanager_reminder_adapter.dart';

class DeviceBackgroundReminderDependencies {
  const DeviceBackgroundReminderDependencies._();

  static ReminderBackgroundEvaluationWorker createWorker() =>
      ReminderBackgroundEvaluationWorker(
        openDiagnosticConnection: _openDiagnosticConnection,
        openDependenciesWithDiagnostics: _open,
      );

  static ReminderNotificationDiagnosticWorker
  createNotificationDiagnosticWorker() => ReminderNotificationDiagnosticWorker(
    openDependencies: () async {
      final ReminderBackgroundWorkDependencies dependencies = await _open();
      return ReminderNotificationDiagnosticDependencies(
        notificationService: dependencies.notificationService,
        close: () async {
          try {
            await dependencies.close();
          } finally {
            await dependencies.closeDiagnostics();
          }
        },
      );
    },
  );

  static Future<ReminderExecutionDiagnosticConnection>
  _openDiagnosticConnection() async {
    final AppDatabase database = AppDatabase();
    try {
      await database.customSelect('SELECT 1').getSingle();
      return ReminderExecutionDiagnosticConnection(
        store: DriftReminderExecutionDiagnosticStore(database),
        close: database.close,
      );
    } catch (error, stackTrace) {
      try {
        await database.close();
      } catch (closeError, closeStackTrace) {
        developer.log(
          'Could not close the diagnostic database after initialization '
          'failed.',
          name: 'momentum.reminders.diagnostics',
          error: closeError,
          stackTrace: closeStackTrace,
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  static Future<ReminderBackgroundWorkDependencies> _open([
    ReminderExecutionDiagnosticConnection? externalDiagnosticConnection,
  ]) async {
    final AppDatabase database = AppDatabase();
    ReminderExecutionDiagnosticConnection? ownedDiagnosticConnection;
    ReminderExecutionDiagnosticConnection? diagnosticConnection =
        externalDiagnosticConnection;
    try {
      await database.customSelect('SELECT 1').getSingle();
      if (diagnosticConnection == null) {
        try {
          diagnosticConnection = await _openDiagnosticConnection();
          ownedDiagnosticConnection = diagnosticConnection;
        } catch (error) {
          developer.log(
            'Reminder diagnostics are unavailable '
            '(${error.runtimeType}); continuing without persistence.',
            name: 'momentum.reminders.diagnostics',
          );
        }
      }
      final ReminderExecutionDiagnosticStore diagnosticStore =
          diagnosticConnection?.store ??
          const NoOpReminderExecutionDiagnosticStore();
      final DriftReminderRepository reminderRepository =
          DriftReminderRepository(database);
      final DriftReminderWorkAttemptStore attemptStore =
          DriftReminderWorkAttemptStore(database);
      final DriftTaskRepository taskRepository = DriftTaskRepository(database);
      final SystemReminderEvaluationClock clock =
          const SystemReminderEvaluationClock();
      final DeviceIanaTimezoneResolver timezoneResolver =
          DeviceIanaTimezoneResolver();
      final ReminderEvaluationCoordinator coordinator =
          ReminderEvaluationCoordinator(
            reminderRepository: reminderRepository,
            taskRepository: taskRepository,
            clock: clock,
            timezoneResolver: timezoneResolver,
          );
      final ReminderNotificationService notificationService =
          ReminderNotificationService(PluginReminderNotificationAdapter());
      final ReminderNotificationDeliveryService deliveryService =
          ReminderNotificationDeliveryService(
            reminderRepository: reminderRepository,
            coordinator: coordinator,
            notificationService: notificationService,
            clock: clock,
            attemptStore: attemptStore,
            contentProvider:
                const RuleBasedReminderNotificationContentProvider(),
          );
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final ReminderWorkScheduler scheduler = ReminderWorkScheduler(
        reminderRepository: reminderRepository,
        timezoneResolver: timezoneResolver,
        clock: clock,
        workManager: WorkmanagerReminderAdapter(workmanager: Workmanager()),
        scheduleStore: SharedPreferencesReminderWorkScheduleStore(preferences),
        attemptStore: attemptStore,
        diagnosticStore: diagnosticStore,
      );
      return ReminderBackgroundWorkDependencies(
        coordinator: coordinator,
        attemptStore: attemptStore,
        notificationDeliveryService: deliveryService,
        notificationService: notificationService,
        clock: clock,
        reconcile: (String runningUniqueName) =>
            scheduler.reconcile(runningUniqueName: runningUniqueName),
        close: database.close,
        closeDiagnostics: ownedDiagnosticConnection?.close ?? _closeNoop,
        diagnosticStore: diagnosticStore,
      );
    } catch (error, stackTrace) {
      try {
        await database.close();
      } catch (closeError, closeStackTrace) {
        developer.log(
          'Could not close the database after opening background '
          'dependencies failed.',
          name: 'momentum.reminders.background',
          error: closeError,
          stackTrace: closeStackTrace,
        );
      }
      if (ownedDiagnosticConnection != null) {
        try {
          await ownedDiagnosticConnection.close();
        } catch (closeError, closeStackTrace) {
          developer.log(
            'Could not close the diagnostic database after opening background '
            'dependencies failed.',
            name: 'momentum.reminders.background',
            error: closeError,
            stackTrace: closeStackTrace,
          );
        }
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

Future<void> _closeNoop() async {}
