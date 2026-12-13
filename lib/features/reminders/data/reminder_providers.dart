import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/core/database/app_database.dart';
import 'package:momentum/features/reminders/application/reminder_evaluation_coordinator.dart';
import 'package:momentum/features/reminders/data/drift_reminder_repository.dart';
import 'package:momentum/features/reminders/data/iana_timezone_resolver.dart';
import 'package:momentum/features/reminders/domain/reminder_check_in_window.dart';
import 'package:momentum/features/reminders/domain/reminder_preferences.dart';
import 'package:momentum/features/reminders/domain/reminder_repository.dart';
import 'package:momentum/features/tasks/data/task_providers.dart';
import 'package:momentum/features/tasks/domain/task_repository.dart';

final Provider<ReminderRepository> reminderRepositoryProvider =
    Provider<ReminderRepository>((Ref ref) {
      final AppDatabase database = ref.watch(appDatabaseProvider);
      return DriftReminderRepository(database);
    });

final StreamProvider<ReminderPreferences> reminderPreferencesProvider =
    StreamProvider<ReminderPreferences>((Ref ref) {
      final ReminderRepository repository = ref.watch(
        reminderRepositoryProvider,
      );
      return repository.watchPreferences();
    });

final StreamProvider<List<ReminderCheckInWindow>>
reminderWindowPreferencesProvider = StreamProvider<List<ReminderCheckInWindow>>(
  (Ref ref) {
    final ReminderRepository repository = ref.watch(reminderRepositoryProvider);
    return repository.watchWindowPreferences();
  },
);

final Provider<ReminderEvaluationClock> reminderEvaluationClockProvider =
    Provider<ReminderEvaluationClock>(
      (Ref ref) => const SystemReminderEvaluationClock(),
    );

final Provider<IanaTimezoneResolver> ianaTimezoneResolverProvider =
    Provider<IanaTimezoneResolver>((Ref ref) => DeviceIanaTimezoneResolver());

final Provider<ReminderEvaluationCoordinator>
reminderEvaluationCoordinatorProvider = Provider<ReminderEvaluationCoordinator>(
  (Ref ref) {
    final ReminderRepository reminderRepository = ref.watch(
      reminderRepositoryProvider,
    );
    final TaskRepository taskRepository = ref.watch(taskRepositoryProvider);
    final ReminderEvaluationClock clock = ref.watch(
      reminderEvaluationClockProvider,
    );
    final IanaTimezoneResolver timezoneResolver = ref.watch(
      ianaTimezoneResolverProvider,
    );
    return ReminderEvaluationCoordinator(
      reminderRepository: reminderRepository,
      taskRepository: taskRepository,
      clock: clock,
      timezoneResolver: timezoneResolver,
    );
  },
);
