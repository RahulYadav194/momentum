import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme_controller.dart';
import '../reminders/application/reminder_notification_diagnostic_worker.dart';
import '../reminders/data/reminder_notification_providers.dart';
import '../reminders/data/reminder_providers.dart';
import '../reminders/domain/reminder_notification_capability.dart';
import '../reminders/domain/reminder_preferences.dart';

/// Lets the user choose between the system, light and dark themes.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _updatingReminders = false;
  bool _diagnosticEnqueueing = false;

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final AsyncValue<ReminderPreferences> preferences = ref.watch(
      reminderPreferencesProvider,
    );
    final AsyncValue<ReminderNotificationCapability> capability = ref.watch(
      reminderNotificationCapabilityProvider,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: <Widget>[
          const _SectionHeader('Reminders'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Opt in to useful daily check-in opportunities. Momentum may '
              'notify you when a check-in can help; notifications are not '
              'guaranteed and do not change your tasks or Goals.',
            ),
          ),
          preferences.when(
            data: (ReminderPreferences value) => SwitchListTile(
              title: const Text('Daily reminders'),
              subtitle: const Text(
                'Allow Momentum to offer relevant task check-ins',
              ),
              value: value.remindersEnabled,
              onChanged: _updatingReminders
                  ? null
                  : (bool enabled) => _updateReminders(enabled),
            ),
            loading: () => const ListTile(
              title: Text('Daily reminders'),
              subtitle: Text('Loading reminder preferences…'),
            ),
            error: (Object error, StackTrace stackTrace) => ListTile(
              title: const Text('Daily reminders'),
              subtitle: const Text('Reminder preferences could not be loaded.'),
              trailing: IconButton(
                tooltip: 'Retry loading reminder preferences',
                onPressed: () => ref.invalidate(reminderPreferencesProvider),
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
          capability.when(
            data: (ReminderNotificationCapability value) => _CapabilityStatus(
              capability: value,
              onOpenSettings: value.isSupported
                  ? _openNotificationSettings
                  : null,
            ),
            loading: () => const ListTile(
              title: Text('Notification status'),
              subtitle: Text('Checking notification availability…'),
            ),
            error: (Object error, StackTrace stackTrace) => ListTile(
              title: const Text('Notification status'),
              subtitle: const Text(
                'Notification availability could not be checked.',
              ),
              trailing: IconButton(
                tooltip: 'Retry notification status',
                onPressed: () =>
                    ref.invalidate(reminderNotificationCapabilityProvider),
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
          const _SectionHeader('Appearance'),
          RadioGroup<ThemeMode>(
            groupValue: themeMode,
            onChanged: (ThemeMode? mode) {
              if (mode != null) {
                ref.read(themeModeProvider.notifier).setThemeMode(mode);
              }
            },
            child: const Column(
              children: <Widget>[
                RadioListTile<ThemeMode>(
                  value: ThemeMode.system,
                  title: Text('System'),
                  subtitle: Text('Follow the theme set on your device'),
                ),
                RadioListTile<ThemeMode>(
                  value: ThemeMode.light,
                  title: Text('Light'),
                  subtitle: Text('Always use the light theme'),
                ),
                RadioListTile<ThemeMode>(
                  value: ThemeMode.dark,
                  title: Text('Dark'),
                  subtitle: Text('Always use the dark theme'),
                ),
              ],
            ),
          ),
          if (kDebugMode) ...<Widget>[
            const _SectionHeader('Debug diagnostics'),
            ListTile(
              title: const Text('Send background notification test'),
              subtitle: const Text(
                'Queue one generic test notification through WorkManager.',
              ),
              trailing: IconButton(
                tooltip: 'Queue notification diagnostic',
                onPressed: _diagnosticEnqueueing
                    ? null
                    : _enqueueNotificationDiagnostic,
                icon: _diagnosticEnqueueing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.notifications_active_outlined),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _updateReminders(bool enabled) async {
    if (_updatingReminders) {
      return;
    }
    setState(() => _updatingReminders = true);
    try {
      if (!enabled) {
        await ref.read(reminderRepositoryProvider).setRemindersEnabled(false);
        return;
      }

      final bool confirmed =
          await showDialog<bool>(
            context: context,
            builder: (BuildContext context) => AlertDialog(
              title: const Text('Enable daily reminders?'),
              content: const Text(
                'Android may ask for notification permission. Momentum will '
                'only notify when a check-in is useful.',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Not now'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Continue'),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirmed || !mounted) {
        return;
      }

      final ReminderNotificationCapability updated = await ref
          .read(reminderNotificationServiceProvider)
          .requestPermission();
      ref.invalidate(reminderNotificationCapabilityProvider);
      if (!updated.canNotify) {
        _showReminderMessage(
          updated.description,
          offerSettings: updated.isSupported,
        );
        return;
      }
      await ref.read(reminderRepositoryProvider).setRemindersEnabled(true);
    } catch (error) {
      if (mounted) {
        _showReminderMessage('Could not update reminder settings: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _updatingReminders = false);
      }
    }
  }

  Future<void> _openNotificationSettings() async {
    try {
      await ref
          .read(reminderNotificationServiceProvider)
          .openNotificationSettings();
    } catch (error) {
      if (mounted) {
        _showReminderMessage('Could not open notification settings: $error');
      }
    }
  }

  Future<void> _enqueueNotificationDiagnostic() async {
    setState(() => _diagnosticEnqueueing = true);
    try {
      final String runId = await enqueueNotificationDiagnosticWork();
      if (mounted) {
        _showReminderMessage(
          'Background notification diagnostic queued ($runId).',
        );
      }
    } catch (error, stackTrace) {
      developer.log(
        'Could not queue background notification diagnostic.',
        name: 'momentum.reminders.diagnostic',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showReminderMessage('Could not queue notification diagnostic: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _diagnosticEnqueueing = false);
      }
    }
  }

  void _showReminderMessage(String message, {bool offerSettings = false}) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        action: offerSettings
            ? SnackBarAction(
                label: 'Settings',
                onPressed: () => _openNotificationSettings(),
              )
            : null,
      ),
    );
  }
}

class _CapabilityStatus extends StatelessWidget {
  const _CapabilityStatus({
    required this.capability,
    required this.onOpenSettings,
  });

  final ReminderNotificationCapability capability;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final bool needsSettings =
        capability.permission == ReminderNotificationPermission.denied ||
        capability.appNotifications ==
            ReminderNotificationAvailability.disabled ||
        capability.checkInChannel == ReminderNotificationAvailability.disabled;
    return ListTile(
      title: const Text('Notification status'),
      subtitle: Text(capability.description),
      trailing: needsSettings && onOpenSettings != null
          ? TextButton(
              onPressed: onOpenSettings,
              child: const Text('System settings'),
            )
          : null,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
