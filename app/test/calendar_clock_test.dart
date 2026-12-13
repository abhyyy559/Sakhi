import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/utils/clock.dart';

void main() {
  testWidgets('an open app refreshes on midnight and on foreground resume', (
    tester,
  ) async {
    var wallTime = DateTime(2026, 12, 31, 23, 59, 59);
    final container = ProviderContainer(
      overrides: [nowProvider.overrideWith((ref) => wallTime)],
    );
    try {
      container.listen(calendarClockRefreshProvider, (_, _) {});
      expect(container.read(nowProvider), wallTime);

      wallTime = DateTime(2027, 1, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(container.read(nowProvider), wallTime);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      wallTime = DateTime(2027, 1, 3, 10);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(container.read(nowProvider), wallTime);
    } finally {
      container.dispose();
    }
  });
}
