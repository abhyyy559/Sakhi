import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/lock/widgets/pin_pad.dart';

/// Focused regressions for the PIN-pad stale-capture defect (TEST_PLAN.md,
/// Group C). The pad must not deliver an old four-digit PIN after the user
/// has backed out of that capture, but a fresh full PIN must still complete.
void main() {
  Future<void> tapKeys(WidgetTester tester, String keys) async {
    for (final key in keys.split('')) {
      await tester.tap(find.text(key));
      await tester.pump();
    }
  }

  Widget buildPad(void Function(String) onCompleted) => MaterialApp(
    home: Scaffold(body: PinPad(onCompleted: onCompleted)),
  );

  testWidgets('backspace cancels the pending four-digit completion', (
    tester,
  ) async {
    final completed = <String>[];
    await tester.pumpWidget(buildPad(completed.add));

    await tapKeys(tester, '1234');
    // The fourth digit schedules completion at 120ms; back out before it.
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump(const Duration(milliseconds: 200));

    expect(completed, isEmpty);
  });

  testWidgets('a new four-digit capture completes after a backspace', (
    tester,
  ) async {
    final completed = <String>[];
    await tester.pumpWidget(buildPad(completed.add));

    await tapKeys(tester, '1234');
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    await tapKeys(tester, '5');
    await tester.pump(const Duration(milliseconds: 200));

    expect(completed, equals(['1235']));
  });
}
