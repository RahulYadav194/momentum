import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/data/reminder_notification_adapter.dart';
import 'package:momentum/features/reminders/domain/reminder_notification_capability.dart';

const MethodChannel _runtimeChannel = MethodChannel(
  'com.rahulyadav.momentum/notification_capability',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeAndroidNotificationsPlugin androidPlugin;
  late ReminderNotificationAdapter adapter;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    androidPlugin = _FakeAndroidNotificationsPlugin();
    FlutterLocalNotificationsPlatform.instance = androidPlugin;
    adapter = PluginReminderNotificationAdapter(
      runtimeChannel: _runtimeChannel,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_runtimeChannel, null);
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    debugDefaultTargetPlatformOverride = null;
  });

  void setRuntimeInfo({int apiLevel = 36, bool permissionGranted = true}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_runtimeChannel, (MethodCall call) async {
          expect(call.method, 'getNotificationRuntimeInfo');
          return <String, Object>{
            'apiLevel': apiLevel,
            'permissionGranted': permissionGranted,
          };
        });
  }

  test('returns valid permission, app and channel capability', () async {
    setRuntimeInfo();

    final ReminderNotificationCapability capability = await adapter
        .getCapability();

    expect(capability.permission, ReminderNotificationPermission.granted);
    expect(
      capability.appNotifications,
      ReminderNotificationAvailability.enabled,
    );
    expect(capability.checkInChannel, ReminderNotificationAvailability.enabled);
    expect(capability.canNotify, isTrue);
  });

  test('reports runtime permission denial independently', () async {
    setRuntimeInfo(permissionGranted: false);

    final ReminderNotificationCapability capability = await adapter
        .getCapability();

    expect(capability.permission, ReminderNotificationPermission.denied);
    expect(
      capability.appNotifications,
      ReminderNotificationAvailability.enabled,
    );
    expect(capability.canNotify, isFalse);
  });

  test('reports application notifications disabled', () async {
    setRuntimeInfo();
    androidPlugin.notificationsEnabled = false;

    final ReminderNotificationCapability capability = await adapter
        .getCapability();

    expect(capability.permission, ReminderNotificationPermission.granted);
    expect(
      capability.appNotifications,
      ReminderNotificationAvailability.disabled,
    );
    expect(capability.canNotify, isFalse);
  });

  test('reports check-in channel disabled', () async {
    setRuntimeInfo();
    androidPlugin.channelImportance = Importance.none;

    final ReminderNotificationCapability capability = await adapter
        .getCapability();

    expect(
      capability.checkInChannel,
      ReminderNotificationAvailability.disabled,
    );
    expect(capability.canNotify, isFalse);
  });

  test('does not require runtime permission before Android 13', () async {
    setRuntimeInfo(apiLevel: 32, permissionGranted: false);

    final ReminderNotificationCapability capability = await adapter
        .getCapability();

    expect(capability.permission, ReminderNotificationPermission.notRequired);
    expect(capability.canNotify, isTrue);
  });

  test('propagates capability channel errors instead of allowing delivery', () {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_runtimeChannel, (MethodCall call) async {
          throw PlatformException(code: 'capability_unavailable');
        });

    expect(adapter.getCapability(), throwsA(isA<PlatformException>()));
  });

  test('rejects a missing capability response', () {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_runtimeChannel, (MethodCall call) async {
          return null;
        });

    expect(adapter.getCapability(), throwsA(isA<StateError>()));
  });
}

class _FakeAndroidNotificationsPlugin
    extends AndroidFlutterLocalNotificationsPlugin {
  bool notificationsEnabled = true;
  Importance channelImportance = Importance.defaultImportance;

  @override
  Future<bool> initialize({
    required AndroidInitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async => true;

  @override
  Future<bool?> areNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<List<AndroidNotificationChannel>?> getNotificationChannels() async =>
      <AndroidNotificationChannel>[
        AndroidNotificationChannel(
          PluginReminderNotificationAdapter.channelId,
          PluginReminderNotificationAdapter.channelName,
          description: PluginReminderNotificationAdapter.channelDescription,
          importance: channelImportance,
        ),
      ];
}
