import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/shared/widgets/async_state.dart';

void main() {
  testWidgets('error retry remains readable and tappable at large text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    bool retried = false;

    await tester.pumpWidget(
      MaterialApp(
        builder: (BuildContext context, Widget? child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 260,
              child: AsyncErrorState(
                message: 'Could not load tasks. Please try again.',
                retryLabel: 'Retry tasks',
                onRetry: () => retried = true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder retryLabel = find.text('Retry tasks');
    final Finder retryButton = find.ancestor(
      of: retryLabel,
      matching: find.byWidgetPredicate(
        (Widget widget) => widget is ButtonStyleButton,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(retryButton, findsOneWidget);
    expect(tester.getSize(retryButton).height, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(retryButton).getSemanticsData().label,
      contains('Retry tasks'),
    );

    await tester.tap(retryLabel);
    expect(retried, isTrue);
  });
}
