import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum/app/app.dart';
import 'package:momentum/app/router.dart';
import 'package:momentum/core/theme/theme_controller.dart';
import 'package:momentum/features/reminders/application/reminder_evaluation_coordinator.dart';
import 'package:momentum/features/reminders/application/reminder_work_scheduler.dart';
import 'package:momentum/features/reminders/data/reminder_notification_providers.dart';
import 'package:momentum/features/reminders/data/reminder_providers.dart';
import 'package:momentum/features/reminders/data/reminder_work_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_reminder_notification_adapter.dart';

/// Creates a [SharedPreferences] instance backed by [values].
///
/// The plugin is replaced with an in-memory store, so no platform channel is
/// involved and the result is deterministic.
Future<SharedPreferences> createTestPreferences(
  Map<String, Object> values,
) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Builds the application under test with the given [preferences] injected.
///
/// A fresh [router] is created for every test, because a [GoRouter] keeps
/// navigation state that must not leak between tests.
///
/// Extra [overrides] are applied on top of the defaults, which lets widget
/// tests substitute fake repositories or streams.
Widget buildTestApp({
  required SharedPreferences preferences,
  GoRouter? router,
  List<dynamic> overrides = const <dynamic>[],
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      routerProvider.overrideWithValue(router ?? createRouter()),
      ianaTimezoneResolverProvider.overrideWithValue(
        _TestUtcTimezoneResolver(),
      ),
      reminderNotificationAdapterProvider.overrideWithValue(
        FakeReminderNotificationAdapter(),
      ),
      reminderWorkReconcilerProvider.overrideWithValue(
        const _TestReminderWorkReconciler(),
      ),
      ...overrides,
    ],
    child: const MomentumApp(),
  );
}

class _TestReminderWorkReconciler implements ReminderWorkReconciler {
  const _TestReminderWorkReconciler();

  @override
  Future<void> reconcile({String? runningUniqueName}) async {}
}

class _TestUtcTimezoneResolver implements IanaTimezoneResolver {
  @override
  Future<IanaReminderTimezoneSnapshot> resolve() async =>
      const _TestUtcTimezoneSnapshot();
}

class _TestUtcTimezoneSnapshot implements IanaReminderTimezoneSnapshot {
  const _TestUtcTimezoneSnapshot();

  @override
  String get identifier => 'Etc/UTC';

  @override
  DateTime localDateTimeAt(DateTime instant) => DateTime(
    instant.toUtc().year,
    instant.toUtc().month,
    instant.toUtc().day,
    instant.toUtc().hour,
    instant.toUtc().minute,
    instant.toUtc().second,
  );

  @override
  DateTime resolveLocalStart({
    required DateTime civilDate,
    required int minuteOfDay,
  }) => DateTime.utc(
    civilDate.year,
    civilDate.month,
    civilDate.day,
    minuteOfDay ~/ 60,
    minuteOfDay % 60,
  );
}
