import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/database/app_database.dart';
import '../../tasks/data/drift_task_repository.dart';
import '../application/reminder_background_worker.dart';
import '../application/reminder_evaluation_coordinator.dart';
import '../application/reminder_notification_delivery_service.dart';
import '../application/reminder_notification_diagnostic_worker.dart';
import '../application/reminder_work_scheduler.dart';
import 'drift_reminder_repository.dart';
import 'drift_reminder_work_attempt_store.dart';
import 'iana_timezone_resolver.dart';
import 'reminder_notification_adapter.dart';
import 'reminder_notification_service.dart';
import 'workmanager_reminder_adapter.dart';

class DeviceBackgroundReminderDependencies {
  const DeviceBackgroundReminderDependencies._();

  static ReminderBackgroundEvaluationWorker createWorker() =>
      ReminderBackgroundEvaluationWorker(openDependencies: _open);

  static ReminderNotificationDiagnosticWorker
  createNotificationDiagnosticWorker() => ReminderNotificationDiagnosticWorker(
    openDependencies: () async {
      final ReminderBackgroundWorkDependencies dependencies = await _open();
      return ReminderNotificationDiagnosticDependencies(
        notificationService: dependencies.notificationService,
        close: dependencies.close,
      );
    },
  );

  static Future<ReminderBackgroundWorkDependencies> _open() async {
    final AppDatabase database = AppDatabase();
    try {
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
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
