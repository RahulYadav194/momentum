enum ReminderNotificationPermission { granted, denied, notRequired, unknown }

enum ReminderNotificationAvailability {
  enabled,
  disabled,
  notRequired,
  unknown,
}

class ReminderNotificationCapability {
  const ReminderNotificationCapability({
    required this.isSupported,
    required this.permission,
    required this.appNotifications,
    required this.checkInChannel,
  });

  const ReminderNotificationCapability.unsupported()
    : isSupported = false,
      permission = ReminderNotificationPermission.unknown,
      appNotifications = ReminderNotificationAvailability.unknown,
      checkInChannel = ReminderNotificationAvailability.unknown;

  final bool isSupported;
  final ReminderNotificationPermission permission;
  final ReminderNotificationAvailability appNotifications;
  final ReminderNotificationAvailability checkInChannel;

  bool get canNotify =>
      isSupported &&
      (permission == ReminderNotificationPermission.granted ||
          permission == ReminderNotificationPermission.notRequired) &&
      (appNotifications == ReminderNotificationAvailability.enabled ||
          appNotifications == ReminderNotificationAvailability.notRequired) &&
      (checkInChannel == ReminderNotificationAvailability.enabled ||
          checkInChannel == ReminderNotificationAvailability.notRequired);

  String get description {
    if (!isSupported) {
      return 'Notifications are not available on this platform.';
    }
    if (permission == ReminderNotificationPermission.denied) {
      return 'Notification permission is off.';
    }
    if (appNotifications == ReminderNotificationAvailability.disabled) {
      return 'Notifications are blocked in Android settings.';
    }
    if (checkInChannel == ReminderNotificationAvailability.disabled) {
      return 'Momentum check-ins are turned off in Android settings.';
    }
    if (canNotify) {
      return 'Notifications are ready. A check-in will only notify when useful.';
    }
    return 'Notification availability could not be verified.';
  }
}
