import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/data/reminder_notification_service.dart';
import 'package:momentum/features/reminders/domain/reminder_notification_capability.dart';

import '../../helpers/fake_reminder_notification_adapter.dart';

void main() {
  test('initializes once and does not request permission on startup', () async {
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter();
    final ReminderNotificationService service = ReminderNotificationService(
      adapter,
    );

    await service.getCapability();
    await service.getCapability();

    expect(adapter.initializeCalls, 1);
    expect(adapter.capabilityReads, 2);
    expect(adapter.permissionRequests, 0);
  });

  test(
    'requests permission only after explicit request and refreshes status',
    () async {
      final FakeReminderNotificationAdapter adapter =
          FakeReminderNotificationAdapter(
            capability: const ReminderNotificationCapability(
              isSupported: true,
              permission: ReminderNotificationPermission.denied,
              appNotifications: ReminderNotificationAvailability.disabled,
              checkInChannel: ReminderNotificationAvailability.enabled,
            ),
            capabilityAfterPermissionRequest:
                const ReminderNotificationCapability(
                  isSupported: true,
                  permission: ReminderNotificationPermission.granted,
                  appNotifications: ReminderNotificationAvailability.enabled,
                  checkInChannel: ReminderNotificationAvailability.enabled,
                ),
          );
      final ReminderNotificationService service = ReminderNotificationService(
        adapter,
      );

      final ReminderNotificationCapability capability = await service
          .requestPermission();

      expect(adapter.permissionRequests, 1);
      expect(capability.canNotify, isTrue);
    },
  );
}
