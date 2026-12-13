import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';

import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';

PartnerSummaryInput _fullInput() => PartnerSummaryInput(
  nextPeriodStart: DateTime(2026, 10, 24),
  dueInDays: 5,
  periodDates: [
    DateTime(2026, 9, 26),
    DateTime(2026, 9, 27),
    DateTime(2026, 9, 28),
  ],
  fertileStart: DateTime(2026, 10, 5),
  fertileEnd: DateTime(2026, 10, 11),
  ovulationDay: DateTime(2026, 10, 10),
  pmsStart: DateTime(2026, 10, 19),
  pmsEnd: DateTime(2026, 10, 23),
);

void main() {
  group('scope enforcement — the safety core', () {
    test('summary keys are always a subset of the canonical whitelist', () {
      final summary = buildPartnerSummary(
        input: _fullInput(),
        enabledFields: PartnerFields.all.toSet(),
      );
      final map = jsonDecode(summary.toJson()) as Map<String, dynamic>;
      final fields = Map<String, dynamic>.from(map['fields'] as Map);
      expect(fields.keys, everyElement(PartnerFields.all.contains));
      expect(fields.keys.toSet(), equals(PartnerFields.all.toSet()));
    });

    test('forbidden vocabulary can never appear in a summary', () {
      final summary = buildPartnerSummary(
        input: _fullInput(),
        enabledFields: PartnerFields.all.toSet(),
      );
      final raw = summary.toJson().toLowerCase();
      for (final word in PartnerFields.neverShared) {
        // Word-boundary-ish check: the raw JSON must not mention the
        // concept at all, as a key or inside a value.
        expect(
          raw.contains('"$word"'),
          isFalse,
          reason: 'summary must never contain "$word"',
        );
      }
      // Explicit spot-checks for the most sensitive concepts.
      for (final word in ['symptom', 'mood', 'note', 'pain']) {
        expect(raw, isNot(contains(word)), reason: 'leaked: $word');
      }
    });

    test('disabled fields are absent, not redacted', () {
      final summary = buildPartnerSummary(
        input: _fullInput(),
        enabledFields: {PartnerFields.nextPeriodEta},
      );
      final map = jsonDecode(summary.toJson()) as Map<String, dynamic>;
      final fields = Map<String, dynamic>.from(map['fields'] as Map);
      expect(fields.keys.toList(), equals([PartnerFields.nextPeriodEta]));
      // The partner cannot even tell which other fields exist.
      expect(fields.containsKey(PartnerFields.fertileWindow), isFalse);
    });

    test('enabled-but-missing values are omitted', () {
      final summary = buildPartnerSummary(
        input: PartnerSummaryInput(),
        enabledFields: PartnerFields.all.toSet(),
      );
      final map = jsonDecode(summary.toJson()) as Map<String, dynamic>;
      final fields = Map<String, dynamic>.from(map['fields'] as Map);
      expect(fields, isEmpty);
    });

    test('fromJson strips unknown keys from a hostile payload', () {
      final hostile = jsonEncode({
        'v': 1,
        'generated_at': '2026-09-26T00:00:00.000',
        'fields': {
          PartnerFields.nextPeriodEta: {'date': '2026-10-24', 'due_in_days': 5},
          'symptoms': ['cramps', 'headache'],
          'mood': 'anxious',
          'notes': 'private note',
        },
      });
      final summary = PartnerSummary.fromJson(hostile);
      final inner = Map<String, dynamic>.from(summary.fields['fields'] as Map);
      expect(inner.keys.toList(), equals([PartnerFields.nextPeriodEta]));
    });

    test('fromJson rejects a future version outright', () {
      final v2 = jsonEncode({
        'v': 2,
        'generated_at': '2026-09-26T00:00:00.000',
        'fields': {
          PartnerFields.nextPeriodEta: {'date': '2026-10-24', 'due_in_days': 5},
        },
      });
      expect(() => PartnerSummary.fromJson(v2), throwsFormatException);
    });

    test('fromJson drops whitelisted fields with malformed value shapes', () {
      final payload = jsonEncode({
        'v': 1,
        'fields': {
          'next_period_eta': 'tampered-string',
          'period_dates': [123],
          'ovulation_day': {'date': 42},
        },
      });
      final summary = PartnerSummary.fromJson(payload);
      expect(summary.fields['fields'] as Map, isEmpty);
    });

    test('received fields contain only renderable calendar values and allowed nested keys', () {
      final summary = PartnerSummary.fromJson(
        jsonEncode({
          'v': 1,
          'generated_at': {},
          'fields': {
            'period_dates': ['2026-02-30'],
            'next_period_eta': {
              'date': '2026-10-24',
              'due_in_days': 5,
              'extra': true,
            },
            'pms_window': {'start': 'yesterday', 'end': 'today'},
            'ovulation_day': {'date': '2028-02-29'},
          },
        }),
      );
      expect(summary.fields['fields'], {
        'ovulation_day': {'date': '2028-02-29'},
      });
      expect(summary.fields['generated_at'], isNull);
    });

    test('fromJson rejects non-object payloads and non-map fields', () {
      expect(() => PartnerSummary.fromJson('["v",1]'), throwsFormatException);
      expect(
        () => PartnerSummary.fromJson('{"v":1,"fields":42}'),
        throwsFormatException,
      );
    });

    test('fromJson rejects a payload with no version', () {
      final noVersion = jsonEncode({
        'generated_at': '2026-09-26T00:00:00.000',
        'fields': <String, dynamic>{},
      });
      expect(() => PartnerSummary.fromJson(noVersion), throwsFormatException);
    });
  });

  test(
    'a paused prediction and an open period share only the logged start',
    () async {
      final start = DateTime(2026, 9, 1);
      final row = Cycle(
        id: 1,
        startDate: start,
        createdAt: start,
        updatedAt: start,
      );
      final container = ProviderContainer(
        overrides: [
          latestDisplayCycleProvider.overrideWith((ref) => Stream.value(row)),
          averageCycleLengthValueProvider.overrideWith((ref) => 28),
          nextPeriodEtaProvider.overrideWith((ref) => null),
          nowProvider.overrideWithValue(DateTime(2026, 9, 25)),
        ],
      );
      addTearDown(container.dispose);
      // Keep the input watched as it is on the pairing screen. A stream with
      // no listeners pauses before its first value in Riverpod 3.
      final input = container.listen(partnerSummaryInputProvider, (_, _) {});
      await container.read(latestDisplayCycleProvider.future);
      final summary = buildPartnerSummary(
        input: input.read(),
        enabledFields: PartnerFields.all.toSet(),
      );
      expect(summary.fields['fields'], {
        PartnerFields.periodDates: ['2026-09-01'],
      });
    },
  );

  group('scope presets', () {
    test('periodTiming enables only the next-period estimate', () {
      expect(
        presetFields(PartnerScopePreset.periodTiming),
        equals({PartnerFields.nextPeriodEta}),
      );
    });

    test('cyclePhases matches the market-validated middle ground', () {
      expect(
        presetFields(PartnerScopePreset.cyclePhases),
        equals({
          PartnerFields.periodDates,
          PartnerFields.fertileWindow,
          PartnerFields.ovulationDay,
          PartnerFields.nextPeriodEta,
        }),
      );
    });

    test('custom resolves from toggles, never from presets', () {
      expect(presetFields(PartnerScopePreset.custom), isEmpty);
    });

    test('storage keys round-trip', () {
      for (final p in PartnerScopePreset.values) {
        expect(PartnerScopePreset.fromStorageKey(p.storageKey), equals(p));
      }
      expect(
        PartnerScopePreset.fromStorageKey('bogus'),
        equals(PartnerScopePreset.periodTiming),
      );
    });
  });

  group('PartnerSummaryInput.derive', () {
    test('derives predictions from aggregates only', () {
      final input = PartnerSummaryInput.derive(
        latestPeriodStart: DateTime(2026, 9, 26),
        avgCycleLength: 28,
        currentPeriodDates: [
          DateTime(2026, 9, 26),
          DateTime(2026, 9, 27),
          DateTime(2026, 8, 1), // older cycle: must be dropped
        ],
        now: DateTime(2026, 10, 19),
      );
      expect(input.nextPeriodStart, equals(DateTime(2026, 10, 24)));
      expect(input.dueInDays, equals(5));
      expect(input.ovulationDay, equals(DateTime(2026, 10, 10)));
      expect(input.fertileStart, equals(DateTime(2026, 10, 5)));
      expect(input.fertileEnd, equals(DateTime(2026, 10, 11)));
      expect(input.pmsStart, equals(DateTime(2026, 10, 19)));
      expect(input.pmsEnd, equals(DateTime(2026, 10, 23)));
      // Current cycle only: the August date is dropped.
      expect(
        input.periodDates,
        equals([DateTime(2026, 9, 26), DateTime(2026, 9, 27)]),
      );
    });

    test('empty input when no cycle is logged', () {
      final input = PartnerSummaryInput.derive(
        latestPeriodStart: null,
        avgCycleLength: 28,
        currentPeriodDates: const [],
      );
      final summary = buildPartnerSummary(
        input: input,
        enabledFields: PartnerFields.all.toSet(),
      );
      final map = jsonDecode(summary.toJson()) as Map<String, dynamic>;
      expect((map['fields'] as Map), isEmpty);
    });
  });

  group('consent copy', () {
    test('every shareable field has plain-language consent copy', () {
      for (final field in PartnerFields.all) {
        final info = PartnerFieldInfo.all[field];
        expect(info, isNotNull, reason: 'missing consent copy for $field');
        expect(info!.title, isNotEmpty);
        expect(info.sees, isNotEmpty);
      }
    });
  });
}
