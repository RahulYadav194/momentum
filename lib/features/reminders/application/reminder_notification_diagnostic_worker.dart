import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../data/reminder_notification_service.dart';
import '../domain/reminder_notification_capability.dart';
import 'reminder_debug_trace.dart';

class ReminderNotificationDiagnosticDependencies {
  const ReminderNotificationDiagnosticDependencies({
    required this.notificationService,
    required this.close,
  });

  final ReminderNotificationService notificationService;
  final Future<void> Function() close;
}

class ReminderNotificationDiagnosticWorker {
  ReminderNotificationDiagnosticWorker({
    required Future<ReminderNotificationDiagnosticDependencies> Function()
    openDependencies,
  }) : _openDependencies = openDependencies;

  static const String taskName = 'momentum.notification_diagnostic.debug.v1';
  static const String workTag = 'momentum.notification_diagnostic.debug';
  static const int notificationId = -900001;
  static const String notificationTitle = 'Momentum Diagnostic Test';
  static const String notificationBody =
      'Background notification delivery is working!';

  final Future<ReminderNotificationDiagnosticDependencies> Function()
  _openDependencies;

  Future<bool> run(Map<String, dynamic>? inputData) async {
    if (!kDebugMode) {
      throw StateError('Notification diagnostics are debug-only.');
    }

    final Object? runIdValue = inputData?['runId'];
    if (runIdValue is! String || runIdValue.isEmpty) {
      throw const FormatException(
        'The notification diagnostic run identifier is missing.',
      );
    }
    final String runId = runIdValue;
    ReminderNotificationDiagnosticDependencies? dependencies;
    Object? failure;
    StackTrace? failureStackTrace;

    reminderDebugTrace(
      'notification_diagnostic_worker_start',
      fields: <String, Object?>{'runId': runId},
    );
    try {
      reminderDebugTrace(
        'notification_diagnostic_dependencies_start',
        fields: <String, Object?>{'runId': runId},
      );
      dependencies = await _openDependencies();
      reminderDebugTrace(
        'notification_diagnostic_dependencies_ready',
        fields: <String, Object?>{'runId': runId},
      );

      final ReminderNotificationCapability capability = await dependencies
          .notificationService
          .getCapability();
      reminderDebugTrace(
        'notification_diagnostic_capability',
        fields: <String, Object?>{
          'runId': runId,
          'canNotify': capability.canNotify,
          'isSupported': capability.isSupported,
          'permission': capability.permission.name,
          'appNotifications': capability.appNotifications.name,
          'checkInChannel': capability.checkInChannel.name,
        },
      );
      if (!capability.canNotify) {
        throw StateError(
          'Notification capability is unavailable: ${capability.description}',
        );
      }

      reminderDebugTrace(
        'notification_diagnostic_adapter_invoked',
        fields: <String, Object?>{
          'runId': runId,
          'notificationId': notificationId,
        },
      );
      await dependencies.notificationService.showCheckIn(
        id: notificationId,
        title: notificationTitle,
        body: notificationBody,
      );
      reminderDebugTrace(
        'notification_diagnostic_platform_accepted',
        fields: <String, Object?>{
          'runId': runId,
          'notificationId': notificationId,
        },
      );
    } catch (error, stackTrace) {
      failure = error;
      failureStackTrace = stackTrace;
    }

    try {
      await dependencies?.close();
    } catch (error, stackTrace) {
      developer.log(
        'Could not close background notification diagnostic dependencies.',
        name: 'momentum.reminders.diagnostic',
        error: error,
        stackTrace: stackTrace,
      );
      if (failure == null) {
        failure = error;
        failureStackTrace = stackTrace;
      }
    }

    final Object? error = failure;
    if (error != null) {
      final StackTrace stackTrace = failureStackTrace!;
      reminderDebugTrace(
        'notification_diagnostic_work_result',
        fields: <String, Object?>{
          'runId': runId,
          'result': 'failure',
          'errorType': error.runtimeType.toString(),
        },
      );
      developer.log(
        'Background notification diagnostic failed.',
        name: 'momentum.reminders.diagnostic',
        error: error,
        stackTrace: stackTrace,
      );
      Error.throwWithStackTrace(error, stackTrace);
    }

    reminderDebugTrace(
      'notification_diagnostic_work_result',
      fields: <String, Object?>{'runId': runId, 'result': 'success'},
    );
    return true;
  }
}

Future<String> enqueueNotificationDiagnosticWork({
  Workmanager? workmanager,
}) async {
  if (!kDebugMode) {
    throw StateError('Notification diagnostics are debug-only.');
  }
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    throw UnsupportedError('Notification diagnostics require Android.');
  }

  final String runId = DateTime.now().toUtc().microsecondsSinceEpoch.toString();
  final String uniqueName = 'momentum.notification_diagnostic.$runId';
  reminderDebugTrace(
    'notification_diagnostic_enqueue_start',
    fields: <String, Object?>{'runId': runId, 'uniqueName': uniqueName},
  );
  try {
    await (workmanager ?? Workmanager()).registerOneOffTask(
      uniqueName,
      ReminderNotificationDiagnosticWorker.taskName,
      inputData: <String, dynamic>{'runId': runId},
      initialDelay: Duration.zero,
      existingWorkPolicy: ExistingWorkPolicy.keep,
      tag: ReminderNotificationDiagnosticWorker.workTag,
    );
    reminderDebugTrace(
      'notification_diagnostic_enqueued',
      fields: <String, Object?>{
        'runId': runId,
        'uniqueName': uniqueName,
        'existingWorkPolicy': ExistingWorkPolicy.keep.name,
      },
    );
    return runId;
  } catch (error, stackTrace) {
    reminderDebugTrace(
      'notification_diagnostic_enqueue_failure',
      fields: <String, Object?>{
        'runId': runId,
        'uniqueName': uniqueName,
        'errorType': error.runtimeType.toString(),
      },
    );
    developer.log(
      'Could not enqueue background notification diagnostic.',
      name: 'momentum.reminders.diagnostic',
      error: error,
      stackTrace: stackTrace,
    );
    Error.throwWithStackTrace(error, stackTrace);
  }
}
