import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/reminder_notification_content.dart';
import '../application/reminder_notification_delivery_service.dart';
import '../domain/reminder_notification_capability.dart';
import 'reminder_notification_adapter.dart';
import 'reminder_notification_service.dart';
import 'reminder_providers.dart';
import 'reminder_work_providers.dart';

final Provider<ReminderNotificationAdapter>
reminderNotificationAdapterProvider = Provider<ReminderNotificationAdapter>(
  (Ref ref) => PluginReminderNotificationAdapter(),
);

final Provider<ReminderNotificationService>
reminderNotificationServiceProvider = Provider<ReminderNotificationService>(
  (Ref ref) => ReminderNotificationService(
    ref.watch(reminderNotificationAdapterProvider),
  ),
);

final FutureProvider<ReminderNotificationCapability>
reminderNotificationCapabilityProvider =
    FutureProvider<ReminderNotificationCapability>(
      (Ref ref) =>
          ref.watch(reminderNotificationServiceProvider).getCapability(),
    );

final Provider<ReminderNotificationContentProvider>
reminderNotificationContentProviderProvider =
    Provider<ReminderNotificationContentProvider>(
      (Ref ref) => const RuleBasedReminderNotificationContentProvider(),
    );

final Provider<ReminderNotificationDeliveryService>
reminderNotificationDeliveryServiceProvider =
    Provider<ReminderNotificationDeliveryService>((Ref ref) {
      return ReminderNotificationDeliveryService(
        reminderRepository: ref.watch(reminderRepositoryProvider),
        coordinator: ref.watch(reminderEvaluationCoordinatorProvider),
        notificationService: ref.watch(reminderNotificationServiceProvider),
        clock: ref.watch(reminderEvaluationClockProvider),
        attemptStore: ref.watch(reminderWorkAttemptStoreProvider),
        contentProvider: ref.watch(reminderNotificationContentProviderProvider),
      );
    });
