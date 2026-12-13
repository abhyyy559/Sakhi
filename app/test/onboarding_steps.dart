import 'package:flutter_test/flutter_test.dart';

/// Use the same visible controls a new user must use. An offscreen tap or a
/// missing action should fail the test rather than bypass the question.
Future<void> choose(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> reachIdentity(
  WidgetTester tester, {
  String role = 'Tracking my own cycle',
}) async {
  await choose(tester, 'Get started');
  await choose(tester, role);
  await choose(tester, 'Continue');
}

Future<void> reachPermissions(
  WidgetTester tester, {
  String role = 'Tracking my own cycle',
}) async {
  await reachIdentity(tester, role: role);
  await choose(tester, 'Prefer not to say');
  await choose(tester, 'Continue');
  await choose(tester, 'Continue');
}
