import 'package:workmanager/workmanager.dart';

import '../application/reminder_work_scheduler.dart';

class WorkmanagerReminderAdapter implements ReminderWorkManager {
  WorkmanagerReminderAdapter({Workmanager? workmanager})
    : _workmanager = workmanager ?? Workmanager();

  final Workmanager _workmanager;

  @override
  Future<ReminderWorkInfo?> getWorkInfo(String uniqueName) async {
    final WorkInfo? workInfo = await _workmanager.getWorkInfo(uniqueName);
    if (workInfo == null) {
      return null;
    }
    return ReminderWorkInfo(
      state: switch (workInfo.state) {
        WorkState.scheduled => ReminderWorkState.scheduled,
        WorkState.running => ReminderWorkState.running,
        _ => ReminderWorkState.finished,
      },
    );
  }

  @override
  Future<void> registerOneOffTask({
    required String uniqueName,
    required String taskName,
    required Map<String, Object> inputData,
    required Duration initialDelay,
    required ReminderWorkConflictPolicy conflictPolicy,
    required String tag,
  }) async {
    await _workmanager.registerOneOffTask(
      uniqueName,
      taskName,
      inputData: Map<String, dynamic>.from(inputData),
      initialDelay: initialDelay,
      existingWorkPolicy: switch (conflictPolicy) {
        ReminderWorkConflictPolicy.keep => ExistingWorkPolicy.keep,
        ReminderWorkConflictPolicy.update => ExistingWorkPolicy.update,
      },
      backoffPolicy: BackoffPolicy.linear,
      backoffPolicyDelay: const Duration(seconds: 30),
      tag: tag,
    );
  }

  @override
  Future<void> cancelByUniqueName(String uniqueName) =>
      _workmanager.cancelByUniqueName(uniqueName);

  @override
  Future<void> cancelByTag(String tag) => _workmanager.cancelByTag(tag);
}
