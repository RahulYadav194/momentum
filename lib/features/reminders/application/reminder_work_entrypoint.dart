import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../data/device_background_reminder_dependencies.dart';
import 'reminder_background_worker.dart';
import 'reminder_debug_trace.dart';
import 'reminder_notification_diagnostic_worker.dart';

Future<void> initializeReminderWorkManager() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return;
  }
  await Workmanager().initialize(reminderWorkCallbackDispatcher);
}

@pragma('vm:entry-point')
void reminderWorkCallbackDispatcher() {
  Workmanager().executeTask((String taskName, Map<String, dynamic>? inputData) {
    reminderDebugTrace(
      'dispatcher_entry',
      fields: <String, Object?>{
        'taskName': taskName,
        'hasInputData': inputData != null,
      },
    );
    if (taskName == ReminderNotificationDiagnosticWorker.taskName) {
      reminderDebugTrace(
        'notification_diagnostic_dispatcher_entry',
        fields: <String, Object?>{'hasInputData': inputData != null},
      );
      reminderDebugTrace('notification_diagnostic_headless_engine_ready');
      if (!kDebugMode) {
        return Future<bool>.error(
          StateError('Notification diagnostics are debug-only.'),
        );
      }
      return DeviceBackgroundReminderDependencies.createNotificationDiagnosticWorker()
          .run(inputData);
    }
    if (taskName != ReminderBackgroundEvaluationWorker.taskName) {
      reminderDebugTrace(
        'dispatcher_ignored_task',
        fields: <String, Object?>{'taskName': taskName},
      );
      developer.log(
        'Ignoring unrecognized background task "$taskName".',
        name: 'momentum.reminders.background',
      );
      return Future<bool>.value(true);
    }
    return DeviceBackgroundReminderDependencies.createWorker()
        .run(inputData)
        .then(mapReminderBackgroundWorkResult);
  });
}
