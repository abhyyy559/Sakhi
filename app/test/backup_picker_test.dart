import 'dart:async';
import 'dart:typed_data';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/backup/presentation/backup_section.dart';

class _Picker extends FileSelectorPlatform {
  final pending = Completer<XFile?>();
  int calls = 0;

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) {
    calls++;
    return pending.future;
  }
}

void main() {
  Future<_Picker> openPicker(WidgetTester tester) async {
    final previous = FileSelectorPlatform.instance;
    addTearDown(() => FileSelectorPlatform.instance = previous);
    final picker = _Picker();
    FileSelectorPlatform.instance = picker;
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: BackupSection())),
      ),
    );
    await tester.tap(find.text('Restore backup'));
    await tester.pump();
    return picker;
  }

  testWidgets('canceling a restore unlocks both actions without a prompt', (
    tester,
  ) async {
    final picker = await openPicker(tester);
    await tester.tap(find.text('Restore backup'));
    await tester.tap(find.text('Export backup'));
    expect(picker.calls, 1);
    picker.pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    for (final tile in tester.widgetList<ListTile>(find.byType(ListTile))) {
      expect(tile.onTap, isNotNull);
    }
  });

  testWidgets('a selected document needs a passphrase before restore', (
    tester,
  ) async {
    final picker = await openPicker(tester);
    picker.pending.complete(
      XFile.fromData(Uint8List(64), name: 'test.sakhibak'),
    );
    // The busy indicator runs while the passphrase dialog is visible.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Enter the passphrase'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
