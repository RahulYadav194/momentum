import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/reminder_debug_trace.dart';
import '../application/reminder_evaluation_lifecycle_controller.dart';
import '../application/reminder_evaluation_result.dart';
import '../data/reminder_notification_providers.dart';
import '../data/reminder_providers.dart';
import '../data/reminder_work_providers.dart';
import '../domain/reminder_check_in_record.dart';
import '../domain/reminder_decision.dart';

class ReminderEvaluationLifecycleListener extends ConsumerStatefulWidget {
  const ReminderEvaluationLifecycleListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ReminderEvaluationLifecycleListener> createState() =>
      _ReminderEvaluationLifecycleListenerState();
}

class _ReminderEvaluationLifecycleListenerState
    extends ConsumerState<ReminderEvaluationLifecycleListener>
    with WidgetsBindingObserver {
  late final ReminderEvaluationLifecycleController _controller;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final coordinator = ref.read(reminderEvaluationCoordinatorProvider);
    _controller = ReminderEvaluationLifecycleController(
      evaluatePass: coordinator.evaluatePass,
      nextWindowStart: coordinator.nextWindowStart,
      clock: ref.read(reminderEvaluationClockProvider),
      scheduler: const TimerReminderEvaluationScheduler(),
      onResult: (result) {
        _reconcileBackgroundWork(trigger: 'evaluation_result');
        for (final item in result.items) {
          final ReminderCheckInRecord? record = item.record;
          if (record != null &&
              record.state == ReminderCheckInState.ready &&
              record.decisionCode == ReminderDecisionReason.eligible) {
            _deliverPersistedRecord(record);
          }
          if (item.outcome == ReminderEvaluationOutcome.error ||
              item.outcome == ReminderEvaluationOutcome.unresolved ||
              item.outcome == ReminderEvaluationOutcome.ambiguousPersistence) {
            final Object error =
                item.error ??
                StateError(
                  'Reminder evaluation ended as ${item.outcome.name}.',
                );
            FlutterError.reportError(
              FlutterErrorDetails(
                exception: error,
                context: ErrorDescription(
                  'while evaluating reminder date ${result.localDateKey} '
                  'for ${item.window?.id ?? 'an unresolved window'} '
                  '(${item.outcome.name})',
                ),
              ),
            );
          }
        }
      },
      onError: (error, stackTrace) {
        reminderDebugTrace(
          'lifecycle_evaluation_error',
          fields: <String, Object?>{'errorType': error.runtimeType.toString()},
        );
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            context: ErrorDescription('while scheduling reminder evaluation'),
          ),
        );
        _reconcileBackgroundWork(trigger: 'evaluation_error');
      },
    );
    reminderDebugTrace('lifecycle_startup');
    unawaited(_controller.start());
    _refreshNotificationCapability();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      reminderDebugTrace(
        'lifecycle_resumed',
        fields: <String, Object?>{'alreadyForeground': _foreground},
      );
      _refreshNotificationCapability(invalidate: true);
      if (_foreground) {
        _reconcileBackgroundWork(trigger: 'resume_while_foreground');
      } else {
        _foreground = true;
        unawaited(_controller.resume());
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.inactive) {
      reminderDebugTrace(
        'lifecycle_not_foreground',
        fields: <String, Object?>{'state': state.name},
      );
      _foreground = false;
      _controller.pause();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _refreshNotificationCapability({bool invalidate = false}) {
    if (invalidate) {
      ref.invalidate(reminderNotificationCapabilityProvider);
    }
    unawaited(
      ref
          .read(reminderNotificationCapabilityProvider.future)
          .then<void>(
            (_) {},
            onError: (Object error, StackTrace stackTrace) {
              FlutterError.reportError(
                FlutterErrorDetails(
                  exception: error,
                  stack: stackTrace,
                  context: ErrorDescription(
                    'while refreshing notification capability',
                  ),
                ),
              );
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(reminderPreferencesProvider, (previous, next) {
      if (previous?.hasValue == true && next.hasValue) {
        _handleReminderSettingsChange();
      }
    });
    ref.listen(reminderWindowPreferencesProvider, (previous, next) {
      if (previous?.hasValue == true && next.hasValue) {
        _handleReminderSettingsChange();
      }
    });
    return widget.child;
  }

  void _handleReminderSettingsChange() {
    reminderDebugTrace(
      'lifecycle_settings_changed',
      fields: <String, Object?>{'foreground': _foreground},
    );
    if (_foreground) {
      unawaited(_controller.reevaluate());
    } else {
      _reconcileBackgroundWork(trigger: 'settings_changed_background');
    }
  }

  void _reconcileBackgroundWork({required String trigger}) {
    if (!mounted) {
      return;
    }
    reminderDebugTrace(
      'lifecycle_reconciliation_request',
      fields: <String, Object?>{'trigger': trigger},
    );
    unawaited(
      ref
          .read(reminderWorkReconcilerProvider)
          .reconcile()
          .then<void>(
            (_) {},
            onError: (Object error, StackTrace stackTrace) {
              FlutterError.reportError(
                FlutterErrorDetails(
                  exception: error,
                  stack: stackTrace,
                  context: ErrorDescription(
                    'while reconciling background reminder work',
                  ),
                ),
              );
            },
          ),
    );
  }

  void _deliverPersistedRecord(ReminderCheckInRecord record) {
    unawaited(
      ref
          .read(reminderNotificationDeliveryServiceProvider)
          .deliverPersisted(
            localDateKey: record.localDateKey,
            windowId: record.windowId,
          )
          .then<void>(
            (_) {},
            onError: (Object error, StackTrace stackTrace) {
              FlutterError.reportError(
                FlutterErrorDetails(
                  exception: error,
                  stack: stackTrace,
                  context: ErrorDescription(
                    'while delivering reminder for ${record.localDateKey}/'
                    '${record.windowId}',
                  ),
                ),
              );
            },
          ),
    );
  }
}
