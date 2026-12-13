import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/core/database/app_database.dart';
import 'package:momentum/core/theme/theme_controller.dart';
import 'package:momentum/features/reminders/data/drift_reminder_repository.dart';
import 'package:momentum/features/reminders/data/reminder_notification_providers.dart';
import 'package:momentum/features/reminders/data/reminder_providers.dart';
import 'package:momentum/features/reminders/domain/reminder_notification_capability.dart';
import 'package:momentum/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_reminder_notification_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late DriftReminderRepository repository;
  late FakeReminderNotificationAdapter adapter;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftReminderRepository(database);
    await repository.getPreferences();
    adapter = FakeReminderNotificationAdapter();
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    final initialPreferences = await repository.getPreferences();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
          reminderRepositoryProvider.overrideWithValue(repository),
          reminderPreferencesProvider.overrideWith(
            (ref) => Stream.value(initialPreferences),
          ),
          reminderNotificationAdapterProvider.overrideWithValue(adapter),
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> disposeSettings(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  testWidgets('enables reminders only after confirmation and permission', (
    WidgetTester tester,
  ) async {
    adapter = FakeReminderNotificationAdapter(
      capability: const ReminderNotificationCapability(
        isSupported: true,
        permission: ReminderNotificationPermission.denied,
        appNotifications: ReminderNotificationAvailability.disabled,
        checkInChannel: ReminderNotificationAvailability.enabled,
      ),
      capabilityAfterPermissionRequest: const ReminderNotificationCapability(
        isSupported: true,
        permission: ReminderNotificationPermission.granted,
        appNotifications: ReminderNotificationAvailability.enabled,
        checkInChannel: ReminderNotificationAvailability.enabled,
      ),
    );
    await pumpSettings(tester);

    expect(
      await repository.getPreferences().then((value) => value.remindersEnabled),
      isFalse,
    );
    await tester.tap(find.byType(SwitchListTile).first);
    await tester.pumpAndSettle();
    expect(adapter.permissionRequests, 0);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(adapter.permissionRequests, 1);
    expect((await repository.getPreferences()).remindersEnabled, isTrue);
    await disposeSettings(tester);
  });

  testWidgets(
    'permission denial leaves reminders disabled and offers settings',
    (WidgetTester tester) async {
      adapter = FakeReminderNotificationAdapter(
        capability: const ReminderNotificationCapability(
          isSupported: true,
          permission: ReminderNotificationPermission.denied,
          appNotifications: ReminderNotificationAvailability.disabled,
          checkInChannel: ReminderNotificationAvailability.enabled,
        ),
      );
      await pumpSettings(tester);

      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect((await repository.getPreferences()).remindersEnabled, isFalse);
      expect(find.text('System settings'), findsOneWidget);
      await tester.tap(find.text('System settings'));
      await tester.pumpAndSettle();
      expect(adapter.settingsOpens, 1);
      await disposeSettings(tester);
    },
  );

  testWidgets('disabling reminders does not change OS permission', (
    WidgetTester tester,
  ) async {
    await repository.setRemindersEnabled(true);
    await pumpSettings(tester);

    await tester.tap(find.byType(SwitchListTile).first);
    await tester.pumpAndSettle();

    expect((await repository.getPreferences()).remindersEnabled, isFalse);
    expect(adapter.permissionRequests, 0);
    await disposeSettings(tester);
  });
}
