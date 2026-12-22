import 'package:momentum/features/reminders/data/reminder_notification_adapter.dart';
import 'package:momentum/features/reminders/domain/reminder_notification_capability.dart';

class FakeReminderNotificationAdapter implements ReminderNotificationAdapter {
  FakeReminderNotificationAdapter({
    ReminderNotificationCapability? capability,
    this.capabilityAfterPermissionRequest,
    this.capabilityError,
    this.showError,
    this.onShow,
    this.onCapabilityRead,
  }) : capability =
           capability ??
           const ReminderNotificationCapability(
             isSupported: true,
             permission: ReminderNotificationPermission.granted,
             appNotifications: ReminderNotificationAvailability.enabled,
             checkInChannel: ReminderNotificationAvailability.enabled,
           );

  ReminderNotificationCapability capability;
  final ReminderNotificationCapability? capabilityAfterPermissionRequest;
  Object? capabilityError;
  Object? showError;
  Future<void> Function()? onShow;
  Future<void> Function()? onCapabilityRead;
  int initializeCalls = 0;
  int capabilityReads = 0;
  int permissionRequests = 0;
  int settingsOpens = 0;
  int showCalls = 0;
  int? lastNotificationId;
  String? lastTitle;
  String? lastBody;

  @override
  Future<void> initialize() async {
    initializeCalls++;
  }

  @override
  Future<ReminderNotificationCapability> getCapability() async {
    capabilityReads++;
    await onCapabilityRead?.call();
    final Object? error = capabilityError;
    if (error != null) {
      throw error;
    }
    return capability;
  }

  @override
  Future<void> showCheckIn({
    required int id,
    required String title,
    required String body,
  }) async {
    showCalls++;
    lastNotificationId = id;
    lastTitle = title;
    lastBody = body;
    await onShow?.call();
    final Object? error = showError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> requestPermission() async {
    permissionRequests++;
    if (capabilityAfterPermissionRequest != null) {
      capability = capabilityAfterPermissionRequest!;
    }
  }

  @override
  Future<void> openNotificationSettings() async {
    settingsOpens++;
  }
}
