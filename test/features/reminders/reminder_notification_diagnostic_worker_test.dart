import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/reminders/application/reminder_notification_diagnostic_worker.dart';
import 'package:momentum/features/reminders/data/reminder_notification_service.dart';
import 'package:momentum/features/reminders/domain/reminder_notification_capability.dart';

import '../../helpers/fake_reminder_notification_adapter.dart';

void main() {
  const Map<String, dynamic> inputData = <String, dynamic>{
    'runId': 'diagnostic-test-run',
  };

  test('sends one generic notification after capability checks pass', () async {
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter();
    int closeCalls = 0;
    final ReminderNotificationDiagnosticWorker worker = _worker(
      adapter,
      onClose: () async => closeCalls++,
    );

    expect(await worker.run(inputData), isTrue);
    expect(adapter.capabilityReads, 1);
    expect(adapter.showCalls, 1);
    expect(adapter.lastNotificationId, -900001);
    expect(adapter.lastTitle, 'Momentum Diagnostic Test');
    expect(adapter.lastBody, 'Background notification delivery is working!');
    expect(closeCalls, 1);
  });

  test('does not submit when notification permission is denied', () async {
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter(
          capability: const ReminderNotificationCapability(
            isSupported: true,
            permission: ReminderNotificationPermission.denied,
            appNotifications: ReminderNotificationAvailability.enabled,
            checkInChannel: ReminderNotificationAvailability.enabled,
          ),
        );
    int closeCalls = 0;
    final ReminderNotificationDiagnosticWorker worker = _worker(
      adapter,
      onClose: () async => closeCalls++,
    );

    await expectLater(worker.run(inputData), throwsA(isA<StateError>()));
    expect(adapter.showCalls, 0);
    expect(closeCalls, 1);
  });

  test('propagates capability bridge errors without submitting', () async {
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter()
          ..capabilityError = PlatformException(code: 'missing-handler');
    final ReminderNotificationDiagnosticWorker worker = _worker(adapter);

    await expectLater(
      worker.run(inputData),
      throwsA(
        isA<PlatformException>().having(
          (PlatformException error) => error.code,
          'code',
          'missing-handler',
        ),
      ),
    );
    expect(adapter.showCalls, 0);
  });

  test('propagates platform submission errors', () async {
    final FakeReminderNotificationAdapter adapter =
        FakeReminderNotificationAdapter()
          ..showError = PlatformException(code: 'submission-failed');
    final ReminderNotificationDiagnosticWorker worker = _worker(adapter);

    await expectLater(
      worker.run(inputData),
      throwsA(
        isA<PlatformException>().having(
          (PlatformException error) => error.code,
          'code',
          'submission-failed',
        ),
      ),
    );
    expect(adapter.showCalls, 1);
  });

  test('rejects missing run identifiers before opening dependencies', () async {
    int dependencyOpens = 0;
    final ReminderNotificationDiagnosticWorker worker =
        ReminderNotificationDiagnosticWorker(
          openDependencies: () async {
            dependencyOpens++;
            return ReminderNotificationDiagnosticDependencies(
              notificationService: ReminderNotificationService(
                FakeReminderNotificationAdapter(),
              ),
              close: () async {},
            );
          },
        );

    await expectLater(worker.run(null), throwsA(isA<FormatException>()));
    expect(dependencyOpens, 0);
  });
}

ReminderNotificationDiagnosticWorker _worker(
  FakeReminderNotificationAdapter adapter, {
  Future<void> Function()? onClose,
}) => ReminderNotificationDiagnosticWorker(
  openDependencies: () async => ReminderNotificationDiagnosticDependencies(
    notificationService: ReminderNotificationService(adapter),
    close: onClose ?? () async {},
  ),
);
