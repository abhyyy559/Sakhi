import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/features/settings/health_context.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'migrates health context and preserves concurrent changes on restart',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({
        'sakhi_pregnant': true,
        'sakhi_health_conditions': ['PCOS'],
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final options = container.read(healthContextProvider.notifier);
      await options.loaded;
      final migrated = container.read(healthContextProvider);
      expect(migrated.pregnant, isTrue);
      expect(migrated.conditions, {'PCOS'});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
      await Future.wait([
        options.setPregnant(false),
        options.toggleCondition('Fibroids'),
      ]);
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(healthContextProvider.notifier).loaded;
      expect(restored.read(healthContextProvider).pregnant, isFalse);
      expect(restored.read(healthContextProvider).conditions, {
        'PCOS',
        'Fibroids',
      });
      expect(prefs.getKeys(), isEmpty);
    },
  );
}
