import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/theme_controller.dart';
import '../application/reminder_execution_diagnostics.dart';
import '../application/reminder_work_attempts.dart';
import '../application/reminder_work_scheduler.dart';
import 'drift_reminder_execution_diagnostic_store.dart';
import 'drift_reminder_work_attempt_store.dart';
import 'reminder_providers.dart';
import 'workmanager_reminder_adapter.dart';

final Provider<ReminderWorkManager> reminderWorkManagerProvider =
    Provider<ReminderWorkManager>((Ref ref) => WorkmanagerReminderAdapter());

final Provider<ReminderWorkScheduleStore> reminderWorkScheduleStoreProvider =
    Provider<ReminderWorkScheduleStore>((Ref ref) {
      final SharedPreferences preferences = ref.watch(
        sharedPreferencesProvider,
      );
      return SharedPreferencesReminderWorkScheduleStore(preferences);
    });

final Provider<ReminderExecutionDiagnosticStore>
reminderExecutionDiagnosticStoreProvider =
    Provider<ReminderExecutionDiagnosticStore>(
      (Ref ref) =>
          DriftReminderExecutionDiagnosticStore(ref.watch(appDatabaseProvider)),
    );

final Provider<ReminderWorkAttemptStore> reminderWorkAttemptStoreProvider =
    Provider<ReminderWorkAttemptStore>(
      (Ref ref) =>
          DriftReminderWorkAttemptStore(ref.watch(appDatabaseProvider)),
    );

final Provider<ReminderWorkReconciler> reminderWorkReconcilerProvider =
    Provider<ReminderWorkReconciler>((Ref ref) {
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
        return const _UnsupportedPlatformWorkReconciler();
      }
      return ReminderWorkScheduler(
        reminderRepository: ref.watch(reminderRepositoryProvider),
        timezoneResolver: ref.watch(ianaTimezoneResolverProvider),
        clock: ref.watch(reminderEvaluationClockProvider),
        workManager: ref.watch(reminderWorkManagerProvider),
        scheduleStore: ref.watch(reminderWorkScheduleStoreProvider),
        attemptStore: ref.watch(reminderWorkAttemptStoreProvider),
        diagnosticStore: ref.watch(reminderExecutionDiagnosticStoreProvider),
      );
    });

class _UnsupportedPlatformWorkReconciler implements ReminderWorkReconciler {
  const _UnsupportedPlatformWorkReconciler();

  @override
  Future<void> reconcile({String? runningUniqueName}) async {}
}
