import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/custom_symptoms.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/symptom_chip.dart';

void main() {
  group('symptomKeyFromLabel', () {
    test('lowercases and joins words with underscores', () {
      expect(symptomKeyFromLabel('Lower back ache'), 'lower_back_ache');
      expect(symptomKeyFromLabel('  Joint   Pain!! '), 'joint_pain');
    });

    test('collapses punctuation runs and trims edge underscores', () {
      expect(symptomKeyFromLabel('--cramps & co--'), 'cramps_co');
    });

    test('returns empty when nothing usable remains', () {
      expect(symptomKeyFromLabel('!!!'), '');
      expect(symptomKeyFromLabel('   '), '');
    });

    test('caps at 24 chars without a trailing underscore', () {
      final key = symptomKeyFromLabel('a very long symptom name indeed yes');
      expect(key.length, lessThanOrEqualTo(24));
      expect(key.endsWith('_'), isFalse);
    });
  });

  group('symptomLabelFromKey / displaySymptomLabel', () {
    test('reconstructs a readable label from a slug', () {
      expect(symptomLabelFromKey('back_ache'), 'Back ache');
      expect(symptomLabelFromKey('joint_pain'), 'Joint pain');
    });

    test('canonical label always wins', () {
      expect(displaySymptomLabel('cramps', customLabel: 'My cramps'), 'Cramps');
    });

    test('custom label beats the reconstructed fallback', () {
      expect(
        displaySymptomLabel('lower_back_ache', customLabel: 'Lower back ache'),
        'Lower back ache',
      );
      expect(displaySymptomLabel('lower_back_ache'), 'Lower back ache');
    });
  });

  group('CustomSymptoms store', () {
    setUp(() async {
      CustomSymptoms.notifier.value = const [];
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      await CustomSymptoms.init();
    });

    test(
      'migrates legacy custom labels and removes their plaintext copy',
      () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'sakhi_custom_symptoms',
          '[["joint_pain","Joint pain"]]',
        );
        await CustomSymptoms.init();
        expect(CustomSymptoms.labelFor('joint_pain'), 'Joint pain');
        expect(prefs.containsKey('sakhi_custom_symptoms'), isFalse);
        CustomSymptoms.notifier.value = const [];
        await CustomSymptoms.init();
        expect(CustomSymptoms.labelFor('joint_pain'), 'Joint pain');
      },
    );

    test('add stores key+label and persists across re-init', () async {
      expect(await CustomSymptoms.add('Joint pain'), isTrue);
      expect(CustomSymptoms.items, [('joint_pain', 'Joint pain')]);
      expect(CustomSymptoms.labelFor('joint_pain'), 'Joint pain');

      // Simulate an app restart: clear in-memory state, reload from prefs.
      CustomSymptoms.notifier.value = const [];
      await CustomSymptoms.init();
      expect(CustomSymptoms.labelFor('joint_pain'), 'Joint pain');
    });

    test('rejects blanks, over-long labels and duplicates', () async {
      expect(await CustomSymptoms.add('   '), isFalse);
      expect(await CustomSymptoms.add('x' * 31), isFalse);
      expect(await CustomSymptoms.add('Joint pain'), isTrue);
      expect(await CustomSymptoms.add('joint pain'), isFalse);
      expect(await CustomSymptoms.add('JOINT PAIN'), isFalse);
      expect(CustomSymptoms.items.length, 1);
    });

    test('rejects anything that collides with the canonical twelve', () async {
      expect(await CustomSymptoms.add('Cramps'), isFalse);
      expect(await CustomSymptoms.add('cramps'), isFalse);
      expect(await CustomSymptoms.add('Breast tenderness'), isFalse);
      expect(await CustomSymptoms.add('breast_tenderness'), isFalse);
      expect(CustomSymptoms.items, isEmpty);
    });

    test('remove drops the choice but keeps other customs', () async {
      await CustomSymptoms.add('Joint pain');
      await CustomSymptoms.add('Dizzy spells');
      await CustomSymptoms.remove('joint_pain');
      expect(CustomSymptoms.items, [('dizzy_spells', 'Dizzy spells')]);
      expect(CustomSymptoms.labelFor('joint_pain'), isNull);
    });
  });
}
