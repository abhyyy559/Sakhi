import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/lock/app_lock.dart';

/// Tests the app-lock controller: PIN set/verify/clear and settings toggles.
/// Secure storage and SharedPreferences are mocked; biometrics are not
/// exercised here (no platform implementation in unit tests).
void main() {
  final stored = <String, String>{};

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});

    const storageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async {
          switch (call.method) {
            case 'read':
              return stored[call.arguments['key'] as String];
            case 'write':
              stored[call.arguments['key'] as String] =
                  call.arguments['value'] as String;
              return null;
            case 'delete':
              stored.remove(call.arguments['key'] as String);
              return null;
            case 'readAll':
              return Map<String, String>.from(stored);
            case 'deleteAll':
              stored.clear();
              return null;
          }
          return null;
        });
  });

  setUp(() {
    stored.clear();
    SharedPreferences.setMockInitialValues({});
  });

  Future<ProviderContainer> makeContainer() async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    // Wait for the async settings load in build().
    for (var i = 0; i < 200; i++) {
      if (container.read(appLockProvider).value != null) break;
      await Future.delayed(const Duration(milliseconds: 10));
    }
    return container;
  }

  test(
    'fresh install: lock off, discreet notifications on by default',
    () async {
      final container = await makeContainer();
      final settings = container.read(appLockProvider).value!;
      expect(settings.lockEnabled, isFalse);
      expect(settings.hasPin, isFalse);
      expect(settings.discreetNotifications, isTrue);
    },
  );

  test('enableWithPin stores a hash, not the PIN', () async {
    final container = await makeContainer();
    await container.read(appLockProvider.notifier).enableWithPin('1234');

    final settings = container.read(appLockProvider).value!;
    expect(settings.lockEnabled, isTrue);
    expect(settings.hasPin, isTrue);

    // The raw PIN must not appear anywhere in storage.
    expect(stored.values.any((v) => v.contains('1234')), isFalse);
    expect(stored['sakhi_pin_hash'], isNotNull);
    expect(stored['sakhi_pin_salt'], isNotNull);
  });

  test('verifyPin accepts the right PIN and rejects wrong ones', () async {
    final container = await makeContainer();
    final notifier = container.read(appLockProvider.notifier);
    await notifier.enableWithPin('1234');

    expect(await notifier.verifyPin('1234'), isTrue);
    expect(await notifier.verifyPin('0000'), isFalse);
    expect(await notifier.verifyPin(''), isFalse);
  });

  test('clearLock removes the PIN and disables the lock', () async {
    final container = await makeContainer();
    final notifier = container.read(appLockProvider.notifier);
    await notifier.enableWithPin('1234');
    await notifier.clearLock();

    final settings = container.read(appLockProvider).value!;
    expect(settings.lockEnabled, isFalse);
    expect(settings.hasPin, isFalse);
    expect(await notifier.verifyPin('1234'), isFalse);
  });

  test('discreet + timeout settings persist across containers', () async {
    final container = await makeContainer();
    final notifier = container.read(appLockProvider.notifier);
    await notifier.setDiscreetNotifications(false);
    await notifier.setLockTimeout(LockTimeout.fiveMinutes);
    container.dispose();

    final fresh = await makeContainer();
    final settings = fresh.read(appLockProvider).value!;
    expect(settings.discreetNotifications, isFalse);
    expect(settings.lockTimeout, LockTimeout.fiveMinutes);
  });

  test(
    'legacy lock stays configured when a stored PIN component is missing',
    () async {
      SharedPreferences.setMockInitialValues({'sakhi_lock_enabled': true});
      stored['sakhi_pin_salt'] = 'old salt';
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appLockProvider);
      for (
        var i = 0;
        i < 100 && container.read(appLockProvider).isLoading;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(container.read(lockConfiguredProvider), isTrue);
      expect(container.read(appLockProvider).hasError, isTrue);
    },
  );

  test('rejects invalid PINs without changing device credentials', () async {
    final container = await makeContainer();
    await expectLater(
      container.read(appLockProvider.notifier).enableWithPin('-123'),
      throwsArgumentError,
    );
    expect(stored, isEmpty);
  });

  test('isValidPin enforces 4 digits', () {
    expect(AppLockController.isValidPin('1234'), isTrue);
    expect(AppLockController.isValidPin('123'), isFalse);
    expect(AppLockController.isValidPin('12345'), isFalse);
    expect(AppLockController.isValidPin('abcd'), isFalse);
    expect(AppLockController.isValidPin('-123'), isFalse);
    expect(AppLockController.isValidPin('0xff'), isFalse);
  });
}
