import '../domain/reminder_notification_capability.dart';
import 'reminder_notification_adapter.dart';

class ReminderNotificationService {
  ReminderNotificationService(this._adapter);

  final ReminderNotificationAdapter _adapter;
  Future<void>? _initialization;

  Future<void> initialize() {
    final Future<void>? existing = _initialization;
    if (existing != null) {
      return existing;
    }
    final Future<void> attempt = _adapter.initialize();
    _initialization = attempt;
    return attempt.catchError((Object error, StackTrace stackTrace) {
      if (identical(_initialization, attempt)) {
        _initialization = null;
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<ReminderNotificationCapability> getCapability() async {
    await initialize();
    return _adapter.getCapability();
  }

  Future<void> showCheckIn({
    required int id,
    required String title,
    required String body,
  }) async {
    await initialize();
    await _adapter.showCheckIn(id: id, title: title, body: body);
  }

  Future<ReminderNotificationCapability> requestPermission() async {
    final ReminderNotificationCapability capability = await getCapability();
    if (!capability.isSupported) {
      return capability;
    }
    if (capability.permission == ReminderNotificationPermission.denied) {
      await _adapter.requestPermission();
    }
    return getCapability();
  }

  Future<void> openNotificationSettings() async {
    await initialize();
    await _adapter.openNotificationSettings();
  }
}
