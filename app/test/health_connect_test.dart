import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/features/health_connect/data/health_connect_gateway.dart';
import 'package:sakhi/features/health_connect/data/repositories/health_connect_repository.dart';
import 'package:sakhi/features/health_connect/presentation/providers/health_connect_providers.dart';
import 'package:sakhi/features/health_connect/presentation/screens/health_connect_screen.dart';
import 'package:sakhi/features/health_connect/presentation/widgets/health_connect_context_card.dart';
import 'package:sakhi/features/health_connect/presentation/widgets/health_connect_foreground_sync.dart';

/// Scriptable fake: no platform channels, no `health` plugin. The "OS"
/// is fully under the test's control — grants, denials, mid-use revokes.
class FakeHealthConnectGateway implements HealthConnectGateway {
  bool available = true;
  final Map<HealthConnectDataType, HealthConnectPermissionState> states = {
    for (final t in HealthConnectDataType.values)
      t: HealthConnectPermissionState.denied,
  };

  /// Types the fake user grants when the OS sheet is "shown".
  final Set<HealthConnectDataType> grantOnRequest = {};

  final Map<HealthConnectDataType, List<ImportedHealthRecord>> records = {};

  /// Every type actually queried — asserts the ungranted-query gate.
  final List<HealthConnectDataType> queriedTypes = [];

  /// When true, readRecords throws (simulates revoke mid-read).
  bool throwOnRead = false;

  int requestCount = 0;
  Set<HealthConnectDataType> requested = {};
  Completer<void>? pendingRead;

  void grantAll() {
    for (final t in HealthConnectDataType.values) {
      states[t] = HealthConnectPermissionState.granted;
    }
  }

  ImportedHealthRecord record(
    HealthConnectDataType type, {
    required DateTime startUtc,
    required DateTime endUtc,
    required double value,
    String unit = 'count',
    String sourcePackage = 'com.example.fit',
    String sourceAppName = 'Fit',
  }) => ImportedHealthRecord(
    dataType: type,
    startUtc: startUtc,
    endUtc: endUtc,
    value: value,
    unit: unit,
    sourcePackage: sourcePackage,
    sourceAppName: sourceAppName,
  );

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<HealthConnectPermissionState> permissionState(
    HealthConnectDataType type,
  ) async => states[type]!;

  @override
  Future<Set<HealthConnectDataType>> requestPermissions(
    Set<HealthConnectDataType> types,
  ) async {
    requestCount++;
    requested = types;
    final granted = grantOnRequest.intersection(types);
    for (final type in granted) {
      states[type] = HealthConnectPermissionState.granted;
    }
    return granted;
  }

  @override
  Future<List<ImportedHealthRecord>> readRecords({
    required HealthConnectDataType type,
    required DateTime start,
    required DateTime end,
  }) async {
    queriedTypes.add(type);
    if (pendingRead != null) await pendingRead!.future;
    if (throwOnRead) throw StateError('revoked mid-read');
    return records[type] ?? const [];
  }
}

void main() {
  late AppDatabase db;
  late FakeHealthConnectGateway gateway;
  late HealthConnectRepository repo;

  // Fixed "now" for determinism: 2026-10-13 12:00 UTC.
  final now = DateTime.utc(2026, 10, 13, 12);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customStatement('PRAGMA foreign_keys = ON;');
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({
      'health_connect.enabled_types': HealthConnectDataType.values
          .map((t) => t.name)
          .toList(),
    });
    gateway = FakeHealthConnectGateway();
    repo = HealthConnectRepository(
      dao: db.healthConnectDao,
      gateway: gateway,
      prefsFuture: SharedPreferences.getInstance(),
    );
  });

  group('reconcile', () {
    test(
      'imports granted types only; denied types are never queried',
      () async {
        gateway.states[HealthConnectDataType.steps] =
            HealthConnectPermissionState.granted;
        gateway.states[HealthConnectDataType.exercise] =
            HealthConnectPermissionState.granted;
        gateway.records[HealthConnectDataType.steps] = [
          gateway.record(
            HealthConnectDataType.steps,
            startUtc: DateTime.utc(2026, 10, 13, 0),
            endUtc: DateTime.utc(2026, 10, 13, 23, 59),
            value: 5000,
          ),
          gateway.record(
            HealthConnectDataType.steps,
            startUtc: DateTime.utc(2026, 10, 12, 0),
            endUtc: DateTime.utc(2026, 10, 12, 23, 59),
            value: 3000,
          ),
        ];
        gateway.records[HealthConnectDataType.exercise] = [
          gateway.record(
            HealthConnectDataType.exercise,
            startUtc: DateTime.utc(2026, 10, 13, 7),
            endUtc: DateTime.utc(2026, 10, 13, 7, 30),
            value: 30,
            unit: 'min',
          ),
        ];

        final report = await repo.reconcile(now: now);

        expect(report.skippedForUnavailable, isFalse);
        expect(await db.healthConnectDao.countAll(), 3);
        // The Android-throws gate: ungranted types must never be queried.
        expect(
          gateway.queriedTypes,
          unorderedEquals([
            HealthConnectDataType.steps,
            HealthConnectDataType.exercise,
          ]),
        );
        final stepsSync = report.types.firstWhere(
          (t) => t.type == HealthConnectDataType.steps,
        );
        expect(stepsSync.state, HealthConnectPermissionState.granted);
        expect(stepsSync.importedCount, 2);
        final sleepSync = report.types.firstWhere(
          (t) => t.type == HealthConnectDataType.sleep,
        );
        expect(sleepSync.state, HealthConnectPermissionState.denied);
        expect(sleepSync.importedCount, 0);
      },
    );

    test('re-running reconcile dedups: no duplicate rows', () async {
      gateway.grantAll();
      gateway.records[HealthConnectDataType.steps] = [
        gateway.record(
          HealthConnectDataType.steps,
          startUtc: DateTime.utc(2026, 10, 13, 0),
          endUtc: DateTime.utc(2026, 10, 13, 23, 59),
          value: 5000,
        ),
      ];

      final first = await repo.reconcile(now: now);
      final second = await repo.reconcile(now: now);

      expect(
        first.types
            .firstWhere((t) => t.type == HealthConnectDataType.steps)
            .importedCount,
        1,
      );
      expect(
        second.types
            .firstWhere((t) => t.type == HealthConnectDataType.steps)
            .importedCount,
        0,
      );
      expect(await db.healthConnectDao.countAll(), 1);
    });

    test(
      'refresh corrects records and preserves ambiguous empty reads as stale',
      () async {
        const type = HealthConnectDataType.steps;
        gateway.states[type] = HealthConnectPermissionState.granted;
        final start = now.subtract(const Duration(hours: 2));
        final end = now.subtract(const Duration(hours: 1));
        for (final count in [100, 80]) {
          gateway.records[type] = [
            gateway.record(
              type,
              startUtc: start,
              endUtc: end,
              value: count.toDouble(),
            ),
          ];
          await repo.reconcile(now: now);
          expect((await repo.dayContext(start.toLocal())).steps!.total, count);
        }
        gateway.throwOnRead = true;
        await repo.reconcile(now: now);
        expect(
          (await repo.dayContext(start.toLocal())).steps!.isFresh,
          isFalse,
        );
        gateway.throwOnRead = false;
        gateway.records[type] = [];
        await repo.reconcile(now: now);
        expect(await db.healthConnectDao.countAll(), 1);
        expect(
          (await repo.dayContext(start.toLocal())).steps!.isFresh,
          isFalse,
        );
        // A nonempty successful snapshot confirms that the earlier row is gone.
        gateway.records[type] = [
          gateway.record(type, startUtc: end, endUtc: now, value: 20),
        ];
        await repo.reconcile(now: now);
        expect(await db.healthConnectDao.countAll(), 1);
        expect((await repo.dayContext(start.toLocal())).steps!.total, 20);
      },
    );

    test('deny-all: no crash, no rows, states recorded', () async {
      final report = await repo.reconcile(now: now);

      expect(report.skippedForUnavailable, isFalse);
      expect(await db.healthConnectDao.countAll(), 0);
      expect(gateway.queriedTypes, isEmpty);
      for (final type in HealthConnectDataType.values) {
        expect(
          await repo.persistedState(type),
          HealthConnectPermissionState.denied,
        );
      }
    });

    test('Health Connect unavailable: reconcile skips silently', () async {
      gateway.available = false;

      final report = await repo.reconcile(now: now);

      expect(report.skippedForUnavailable, isTrue);
      expect(report.types, isEmpty);
      expect(await db.healthConnectDao.countAll(), 0);
    });

    test('revoke mid-use: no crash, old rows stay, data goes stale', () async {
      gateway.states[HealthConnectDataType.steps] =
          HealthConnectPermissionState.granted;
      gateway.records[HealthConnectDataType.steps] = [
        gateway.record(
          HealthConnectDataType.steps,
          startUtc: DateTime.utc(2026, 10, 13, 0),
          endUtc: DateTime.utc(2026, 10, 13, 23, 59),
          value: 5000,
        ),
      ];
      await repo.reconcile(now: now);
      expect(await db.healthConnectDao.countAll(), 1);

      // The user revokes in the OS settings; the next read throws.
      gateway.states[HealthConnectDataType.steps] =
          HealthConnectPermissionState.denied;
      gateway.throwOnRead = true;

      final report = await repo.reconcile(now: now);

      // No throw, denied recorded, previously imported rows untouched.
      expect(
        report.types
            .firstWhere((t) => t.type == HealthConnectDataType.steps)
            .state,
        HealthConnectPermissionState.denied,
      );
      expect(await db.healthConnectDao.countAll(), 1);
      // Stale, never presented as fresh.
      final ctx = await repo.dayContext(DateTime(2026, 10, 13));
      expect(ctx.steps, isNotNull);
      expect(ctx.steps!.isFresh, isFalse);
    });

    test(
      'per-type isolation: one failing type does not abort the rest',
      () async {
        gateway.grantAll();
        gateway.throwOnRead = true;
        gateway.records[HealthConnectDataType.steps] = [
          gateway.record(
            HealthConnectDataType.steps,
            startUtc: DateTime.utc(2026, 10, 13, 0),
            endUtc: DateTime.utc(2026, 10, 13, 23, 59),
            value: 5000,
          ),
        ];

        // readRecords throws for every type here; reconcile must survive.
        final report = await repo.reconcile(now: now);

        expect(report.types, hasLength(4));
        expect(
          report.types.every(
            (t) => t.state == HealthConnectPermissionState.unknown,
          ),
          isTrue,
        );
        expect(await db.healthConnectDao.countAll(), 0);
      },
    );
  });

  group('dedup and timezone normalization', () {
    test('same instant from two zones collapses to one row', () async {
      // 10:30 in +05:30 == 05:00 UTC. Both records describe the same
      // instant; the gateway normalizes to UTC on import.
      final zonePlus530 = DateTime.parse('2026-10-13T10:30:00+05:30');
      final utc = DateTime.utc(2026, 10, 13, 5, 0);
      expect(zonePlus530.toUtc(), utc);

      await db.healthConnectDao.upsertAll([
        HealthConnectRecordsCompanion.insert(
          dataType: HealthConnectDataType.hydration.name,
          startTimeUtcMs: zonePlus530.toUtc().millisecondsSinceEpoch,
          endTimeUtcMs: zonePlus530.toUtc().millisecondsSinceEpoch,
          value: 0.5,
          unit: 'L',
          sourcePackage: 'com.example.fit',
          sourceAppName: const Value('Fit'),
        ),
        HealthConnectRecordsCompanion.insert(
          dataType: HealthConnectDataType.hydration.name,
          startTimeUtcMs: utc.millisecondsSinceEpoch,
          endTimeUtcMs: utc.millisecondsSinceEpoch,
          value: 0.5,
          unit: 'L',
          sourcePackage: 'com.example.fit',
          sourceAppName: const Value('Fit'),
        ),
      ]);

      expect(await db.healthConnectDao.countAll(), 1);
    });

    test('same workout from two apps stays two labeled rows', () async {
      final start = DateTime.utc(2026, 10, 13, 7);
      final end = DateTime.utc(2026, 10, 13, 7, 30);
      await db.healthConnectDao.upsertAll([
        HealthConnectRecordsCompanion.insert(
          dataType: HealthConnectDataType.exercise.name,
          startTimeUtcMs: start.millisecondsSinceEpoch,
          endTimeUtcMs: end.millisecondsSinceEpoch,
          value: 30,
          unit: 'min',
          sourcePackage: 'com.example.fit',
          sourceAppName: const Value('Fit'),
        ),
        HealthConnectRecordsCompanion.insert(
          dataType: HealthConnectDataType.exercise.name,
          startTimeUtcMs: start.millisecondsSinceEpoch,
          endTimeUtcMs: end.millisecondsSinceEpoch,
          value: 30,
          unit: 'min',
          sourcePackage: 'com.example.other',
          sourceAppName: const Value('Other'),
        ),
      ]);

      expect(await db.healthConnectDao.countAll(), 2);
      final ctx = await repo.dayContext(DateTime(2026, 10, 13));
      expect(ctx.exercise, hasLength(2));
      expect(
        ctx.exercise.map((e) => e.sourceLabel),
        containsAll(['Fit', 'Other']),
      );
    });
  });

  group('dayContext', () {
    test('aggregates today with source labels and freshness', () async {
      gateway.grantAll();
      gateway.records[HealthConnectDataType.steps] = [
        gateway.record(
          HealthConnectDataType.steps,
          startUtc: DateTime.utc(2026, 10, 13, 0),
          endUtc: DateTime.utc(2026, 10, 13, 0, 30),
          value: 4000,
        ),
        gateway.record(
          HealthConnectDataType.steps,
          startUtc: DateTime.utc(2026, 10, 13, 1),
          endUtc: DateTime.utc(2026, 10, 13, 1, 30),
          value: 2000,
          sourcePackage: 'com.example.other',
          sourceAppName: 'Other',
        ),
      ];
      gateway.records[HealthConnectDataType.sleep] = [
        gateway.record(
          HealthConnectDataType.sleep,
          startUtc: DateTime.utc(2026, 10, 12, 23),
          endUtc: DateTime.utc(2026, 10, 13, 6, 30),
          value: 7.5,
          unit: 'h',
        ),
      ];
      gateway.records[HealthConnectDataType.hydration] = [
        gateway.record(
          HealthConnectDataType.hydration,
          startUtc: DateTime.utc(2026, 10, 13, 9),
          endUtc: DateTime.utc(2026, 10, 13, 9),
          value: 1.5,
          unit: 'L',
        ),
      ];
      await repo.reconcile(now: now);

      final ctx = await repo.dayContext(DateTime(2026, 10, 13));

      expect(ctx.isEmpty, isFalse);
      expect(ctx.steps!.total, 6000);
      expect(ctx.steps!.sourceLabel, 'Fit + 1 other');
      expect(ctx.steps!.isFresh, isTrue);
      // Sleep that ended today = last night.
      expect(ctx.sleep!.total, 7.5);
      expect(ctx.sleep!.unit, 'h');
      expect(ctx.hydration!.total, 1.5);
      expect(ctx.hydration!.unit, 'L');
    });

    test('empty when nothing imported', () async {
      final ctx = await repo.dayContext(DateTime(2026, 10, 13));
      expect(ctx.isEmpty, isTrue);
    });
  });

  group('connectType / disconnect', () {
    test('OS grants alone do not opt in a fresh installation', () async {
      await (await SharedPreferences.getInstance()).clear();
      gateway.grantAll();
      await repo.reconcile(now: now);
      expect(gateway.queriedTypes, isEmpty);
    });

    test(
      'disconnect wins an in-flight read and stays disconnected on restart',
      () async {
        gateway.grantAll();
        gateway.pendingRead = Completer<void>();
        final sync = repo.reconcile(now: now);
        final disconnect = repo.disconnect();
        gateway.pendingRead!.complete();
        await sync;
        await disconnect;
        gateway.queriedTypes.clear();
        final restarted = HealthConnectRepository(
          dao: db.healthConnectDao,
          gateway: gateway,
          prefsFuture: SharedPreferences.getInstance(),
        );
        await restarted.reconcile(now: now);
        expect(gateway.queriedTypes, isEmpty);
        expect(await db.healthConnectDao.countAll(), 0);
        gateway.grantOnRequest.add(HealthConnectDataType.sleep);
        await restarted.connectType(HealthConnectDataType.sleep);
        expect(gateway.requested, {HealthConnectDataType.sleep});
        expect(gateway.queriedTypes, [HealthConnectDataType.sleep]);
      },
    );

    test('onboarding accepts partial consent in a single OS sheet', () async {
      await (await SharedPreferences.getInstance()).clear();
      gateway.grantOnRequest.add(HealthConnectDataType.hydration);
      expect(await repo.connectAll(), isTrue);
      expect(gateway.requestCount, 1);
      expect(gateway.requested, HealthConnectDataType.values.toSet());
      expect(gateway.queriedTypes, [HealthConnectDataType.hydration]);
    });

    test('granted request imports immediately', () async {
      gateway.grantOnRequest.add(HealthConnectDataType.steps);
      gateway.records[HealthConnectDataType.steps] = [
        gateway.record(
          HealthConnectDataType.steps,
          startUtc: DateTime.utc(2026, 10, 13, 0),
          endUtc: DateTime.utc(2026, 10, 13, 23, 59),
          value: 1234,
        ),
      ];

      final granted = await repo.connectType(HealthConnectDataType.steps);

      expect(granted, isTrue);
      expect(gateway.requestCount, 1);
      expect(await db.healthConnectDao.countAll(), 1);
    });

    test('dismissed sheet: false, no crash, state recorded', () async {
      final granted = await repo.connectType(HealthConnectDataType.sleep);

      expect(granted, isFalse);
      expect(await db.healthConnectDao.countAll(), 0);
      expect(
        await repo.persistedState(HealthConnectDataType.sleep),
        HealthConnectPermissionState.denied,
      );
    });

    test('disconnect drops rows and resets state', () async {
      gateway.grantAll();
      gateway.records[HealthConnectDataType.steps] = [
        gateway.record(
          HealthConnectDataType.steps,
          startUtc: DateTime.utc(2026, 10, 13, 0),
          endUtc: DateTime.utc(2026, 10, 13, 23, 59),
          value: 5000,
        ),
      ];
      await repo.reconcile(now: now);
      expect(await db.healthConnectDao.countAll(), 1);

      await repo.disconnect();

      expect(await db.healthConnectDao.countAll(), 0);
      for (final type in HealthConnectDataType.values) {
        expect(
          await repo.persistedState(type),
          HealthConnectPermissionState.unknown,
        );
      }
    });
  });

  group('widgets', () {
    testWidgets('context card shows labeled values; empty renders nothing', (
      tester,
    ) async {
      final day = DateTime(2026, 10, 13);
      final ctx = HealthConnectDayContext(
        steps: const HealthConnectDayValue(
          total: 8432,
          unit: 'count',
          sourceLabel: 'Fit',
          isFresh: true,
        ),
        sleep: const HealthConnectDayValue(
          total: 7.5,
          unit: 'h',
          sourceLabel: 'SleepApp',
          isFresh: false,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthConnectDayContextProvider(day)
                .overrideWith((ref) async => ctx),
          ],
          child: MaterialApp(
            home: Scaffold(body: HealthConnectContextCard(day: day)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('From Health Connect'), findsOneWidget);
      expect(find.text('8.4k'), findsOneWidget);
      expect(find.text('from Fit'), findsOneWidget);
      expect(find.text('7.5 h'), findsOneWidget);
      // Stale data is labeled, never presented as fresh.
      expect(find.text('from SleepApp · reconnect'), findsOneWidget);
    });

    testWidgets('context card renders nothing when empty', (tester) async {
      final day = DateTime(2026, 10, 13);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthConnectDayContextProvider(day)
                .overrideWith((ref) async => const HealthConnectDayContext()),
          ],
          child: MaterialApp(
            home: Scaffold(body: HealthConnectContextCard(day: day)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('From Health Connect'), findsNothing);
    });

    testWidgets('settings screen lists the four types with Connect buttons', (
      tester,
    ) async {
      gateway.available = true;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthConnectGatewayProvider.overrideWithValue(gateway),
            healthConnectRepositoryProvider.overrideWith(
              (ref) => HealthConnectRepository(
                dao: db.healthConnectDao,
                gateway: gateway,
                prefsFuture: SharedPreferences.getInstance(),
              ),
            ),
          ],
          child: const MaterialApp(home: HealthConnectScreen()),
        ),
      );
      await tester.pumpAndSettle();

      for (final label in ['Steps', 'Sleep', 'Hydration', 'Exercise']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.widgetWithText(FilledButton, 'Connect'), findsNWidgets(4));
    });

    testWidgets('tapping Connect requests the OS permission', (tester) async {
      gateway.available = true;
      gateway.grantOnRequest.add(HealthConnectDataType.steps);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthConnectGatewayProvider.overrideWithValue(gateway),
            healthConnectRepositoryProvider.overrideWith(
              (ref) => HealthConnectRepository(
                dao: db.healthConnectDao,
                gateway: gateway,
                prefsFuture: SharedPreferences.getInstance(),
              ),
            ),
          ],
          child: const MaterialApp(home: HealthConnectScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final connect = find.widgetWithText(FilledButton, 'Connect').first;
      await tester.ensureVisible(connect);
      await tester.pumpAndSettle();
      await tester.tap(connect);
      await tester.pumpAndSettle();

      expect(gateway.requestCount, 1);
      expect(
        gateway.states[HealthConnectDataType.steps],
        HealthConnectPermissionState.granted,
      );
    });

    testWidgets('foreground sync reconciles on launch and on resume', (
      tester,
    ) async {
      var reconciles = 0;
      final fakeRepo = _CountingRepository(
        dao: db.healthConnectDao,
        onReconcile: () => reconciles++,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthConnectRepositoryProvider.overrideWith((ref) => fakeRepo),
          ],
          child: const MaterialApp(
            home: HealthConnectForegroundSync(child: Text('child')),
          ),
        ),
      );
      await tester.pump();
      expect(reconciles, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(reconciles, 2);
      expect(find.text('child'), findsOneWidget);
    });
  });
}

/// Minimal repository stand-in that only counts reconcile calls.
class _CountingRepository extends HealthConnectRepository {
  _CountingRepository({required super.dao, required this.onReconcile})
    : super(
        gateway: _FakeGateway(),
        prefsFuture: SharedPreferences.getInstance(),
      );

  final void Function() onReconcile;

  @override
  Future<HealthConnectSyncReport> reconcile({DateTime? now}) async {
    onReconcile();
    return const HealthConnectSyncReport(
      types: [],
      skippedForUnavailable: false,
    );
  }
}

class _FakeGateway implements HealthConnectGateway {
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<HealthConnectPermissionState> permissionState(
    HealthConnectDataType type,
  ) async => HealthConnectPermissionState.unavailable;

  @override
  Future<Set<HealthConnectDataType>> requestPermissions(
    Set<HealthConnectDataType> types,
  ) async => {};

  @override
  Future<List<ImportedHealthRecord>> readRecords({
    required HealthConnectDataType type,
    required DateTime start,
    required DateTime end,
  }) async => const [];
}
