import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:momentum_notification_capability/momentum_notification_capability.dart';

import '../application/reminder_debug_trace.dart';
import '../domain/reminder_notification_capability.dart';

abstract interface class ReminderNotificationAdapter {
  Future<void> initialize();
  Future<ReminderNotificationCapability> getCapability();
  Future<void> showCheckIn({
    required int id,
    required String title,
    required String body,
  });
  Future<void> requestPermission();
  Future<void> openNotificationSettings();
}

class PluginReminderNotificationAdapter implements ReminderNotificationAdapter {
  PluginReminderNotificationAdapter({
    FlutterLocalNotificationsPlugin? plugin,
    MethodChannel? runtimeChannel,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _runtimeChannel =
           runtimeChannel ??
           const MethodChannel(notificationCapabilityChannelName);

  static const String channelId = 'momentum_check_ins';
  static const String channelName = 'Momentum check-ins';
  static const String channelDescription =
      'Gentle reminders to review your tasks and plans.';

  final FlutterLocalNotificationsPlugin _plugin;
  final MethodChannel _runtimeChannel;
  Future<void>? _initialization;

  @override
  Future<void> initialize() {
    final Future<void>? existing = _initialization;
    if (existing != null) {
      return existing;
    }
    final Future<void> attempt = _initialize();
    _initialization = attempt;
    return attempt.catchError((Object error, StackTrace stackTrace) {
      if (identical(_initialization, attempt)) {
        _initialization = null;
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<void> _initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    final bool? initialized = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_momentum'),
      ),
    );
    if (initialized != true) {
      throw StateError('Android notification plugin initialization failed.');
    }

    final Map<String, Object?> runtime = await _readRuntimeInfo();
    final int apiLevel = _requiredInt(runtime, 'apiLevel');
    if (apiLevel < 26) {
      return;
    }

    final AndroidFlutterLocalNotificationsPlugin androidPlugin =
        _requireAndroidPlugin();
    final List<AndroidNotificationChannel>? channels = await androidPlugin
        .getNotificationChannels();
    if (channels == null) {
      throw StateError('Android notification channels could not be read.');
    }
    if (channels.any((channel) => channel.id == channelId)) {
      return;
    }

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.defaultImportance,
      ),
    );
  }

  @override
  Future<ReminderNotificationCapability> getCapability() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const ReminderNotificationCapability.unsupported();
    }

    final Map<String, Object?> runtime = await _readRuntimeInfo();
    final int apiLevel = _requiredInt(runtime, 'apiLevel');
    final bool permissionGranted = _requiredBool(runtime, 'permissionGranted');
    final AndroidFlutterLocalNotificationsPlugin androidPlugin =
        _requireAndroidPlugin();
    final bool? appNotificationsEnabled = await androidPlugin
        .areNotificationsEnabled();
    if (appNotificationsEnabled == null) {
      throw StateError('Android notification availability could not be read.');
    }

    ReminderNotificationAvailability channelAvailability =
        ReminderNotificationAvailability.notRequired;
    if (apiLevel >= 26) {
      final List<AndroidNotificationChannel>? channels = await androidPlugin
          .getNotificationChannels();
      if (channels == null) {
        throw StateError('Android notification channels could not be read.');
      }
      AndroidNotificationChannel? checkInChannel;
      for (final AndroidNotificationChannel channel in channels) {
        if (channel.id == channelId) {
          checkInChannel = channel;
          break;
        }
      }
      if (checkInChannel == null) {
        throw StateError('The Momentum check-in channel is unavailable.');
      }
      channelAvailability = switch (checkInChannel.importance) {
        Importance.none => ReminderNotificationAvailability.disabled,
        Importance.unspecified => ReminderNotificationAvailability.unknown,
        _ => ReminderNotificationAvailability.enabled,
      };
    }

    return ReminderNotificationCapability(
      isSupported: true,
      permission: apiLevel >= 33
          ? permissionGranted
                ? ReminderNotificationPermission.granted
                : ReminderNotificationPermission.denied
          : ReminderNotificationPermission.notRequired,
      appNotifications: appNotificationsEnabled
          ? ReminderNotificationAvailability.enabled
          : ReminderNotificationAvailability.disabled,
      checkInChannel: channelAvailability,
    );
  }

  @override
  Future<void> showCheckIn({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw StateError('Check-in notifications are not supported here.');
    }
    reminderDebugTrace(
      'platform_notification_api_invoke',
      fields: <String, Object?>{'notificationId': id, 'channelId': channelId},
    );
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.defaultImportance,
          ),
        ),
      );
      reminderDebugTrace(
        'platform_notification_api_return',
        fields: <String, Object?>{'notificationId': id, 'channelId': channelId},
      );
    } catch (error) {
      reminderDebugTrace(
        'platform_notification_api_failure',
        fields: <String, Object?>{
          'notificationId': id,
          'channelId': channelId,
          'errorType': error.runtimeType.toString(),
        },
      );
      rethrow;
    }
  }

  @override
  Future<void> requestPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw StateError('Notification permission is not supported here.');
    }
    final bool? granted = await _requireAndroidPlugin()
        .requestNotificationsPermission();
    if (granted == null) {
      throw StateError('The notification permission request had no result.');
    }
  }

  @override
  Future<void> openNotificationSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw StateError('Notification settings are not supported here.');
    }
    final bool? opened = await _requireAndroidPlugin()
        .openAppNotificationSettings();
    if (opened != true) {
      throw StateError('Android notification settings could not be opened.');
    }
  }

  Future<Map<String, Object?>> _readRuntimeInfo() async {
    reminderDebugTrace('notification_capability_bridge_invoke');
    final Map<String, Object?>? runtime;
    try {
      runtime = await _runtimeChannel.invokeMapMethod<String, Object?>(
        'getNotificationRuntimeInfo',
      );
    } catch (error) {
      reminderDebugTrace(
        'notification_capability_bridge_failure',
        fields: <String, Object?>{'errorType': error.runtimeType.toString()},
      );
      rethrow;
    }
    if (runtime == null) {
      throw StateError('Android notification runtime information is missing.');
    }
    reminderDebugTrace(
      'notification_capability_bridge_return',
      fields: <String, Object?>{
        'apiLevel': runtime['apiLevel'],
        'permissionGranted': runtime['permissionGranted'],
      },
    );
    return runtime;
  }

  int _requiredInt(Map<String, Object?> runtime, String key) {
    final Object? value = runtime[key];
    if (value is! int) {
      throw StateError('Android notification runtime field "$key" is invalid.');
    }
    return value;
  }

  bool _requiredBool(Map<String, Object?> runtime, String key) {
    final Object? value = runtime[key];
    if (value is! bool) {
      throw StateError('Android notification runtime field "$key" is invalid.');
    }
    return value;
  }

  AndroidFlutterLocalNotificationsPlugin _requireAndroidPlugin() {
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) {
      throw StateError('The Android notification plugin is unavailable.');
    }
    return androidPlugin;
  }
}
