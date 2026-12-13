import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Use a distinct iOS Keychain service so an upgrade can copy a key and
/// verify it before deleting the old, migratable item. Updating accessibility
/// in place in flutter_secure_storage 9.x can delete before re-inserting.
const deviceSecureStorage = FlutterSecureStorage(
  iOptions: IOSOptions(
    accountName: 'sakhi.device.v1',
    accessibility: KeychainAccessibility.unlocked_this_device,
  ),
);

const _legacyStorage = FlutterSecureStorage();

Future<void> prepareDeviceSecureStorage() async {
  if (!Platform.isIOS) return;
  final old = await _legacyStorage.readAll();
  for (final entry in old.entries) {
    final existing = await deviceSecureStorage.read(key: entry.key);
    if (existing == null) {
      await deviceSecureStorage.write(key: entry.key, value: entry.value);
    }
    if (await deviceSecureStorage.read(key: entry.key) != entry.value) {
      throw StateError('Could not verify a device key migration');
    }
    await _legacyStorage.delete(key: entry.key);
  }
}

Future<void> eraseDeviceSecureStorage() async {
  if (Platform.isIOS) {
    await _legacyStorage.deleteAll();
    if ((await _legacyStorage.readAll()).isNotEmpty) {
      throw StateError('Legacy secure storage could not be erased');
    }
  }
  await deviceSecureStorage.deleteAll();
  if ((await deviceSecureStorage.readAll()).isNotEmpty) {
    throw StateError('Device secure storage could not be erased');
  }
}
