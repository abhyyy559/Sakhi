import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/database/encrypted_database.dart';
import 'package:sakhi/core/lock/widgets/app_lock_gate.dart';
import 'package:sakhi/core/notifications/reminder_providers.dart';
import 'package:sakhi/core/routing/app_router.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/core/utils/stale_temp_files.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';

/// App bootstrap gate.
///
/// Verifies the database actually opens before the app renders: corruption
/// or file-lock failures land on the retry/start-fresh screen instead of
/// surfacing as a crash at the first query. Also runs the partner-expiry
/// sweep and the stale doctor-report PDF sweep at launch (both idempotent —
/// the partner screen re-reads the stamped state for its renewal prompt).
///
/// Note: the database is NOT encrypted yet (stock sqlite; SQLCipher is on
/// the roadmap) — no copy in this file may claim otherwise.
final appBootstrapProvider = FutureProvider<bool>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  await db.customSelect('SELECT 1').get();
  await ref.watch(partnerRepositoryProvider).sweepExpired();
  await sweepStaleDoctorReportPdfs();
  return true;
});

void main() {
  runApp(const ProviderScope(child: SakhiApp()));
}

class SakhiApp extends ConsumerWidget {
  const SakhiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bootstrap = ref.watch(appBootstrapProvider);
    return bootstrap.when(
      data: (_) {
        final router = ref.watch(appRouterProvider);
        // Keeps the on-device reminder schedule in sync with cycle data:
        // runs on launch and re-runs whenever predictions change.
        ref.watch(notificationSyncProvider);
        // The lock overlay lives INSIDE MaterialApp (via builder) so it
        // gets Directionality, Theme, Localizations, and a Navigator —
        // LockScreen builds a Scaffold and uses showDialog for PIN reset.
        return MaterialApp.router(
          title: 'Sakhi',
          theme: buildAppTheme(),
          darkTheme: buildDarkAppTheme(),
          themeMode: ThemeMode.system,
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          builder: (context, child) => AppLockGate(child: child!),
        );
      },
      loading: () => MaterialApp(
        theme: buildAppTheme(),
        darkTheme: buildDarkAppTheme(),
        home: const BootstrapSplash(),
        debugShowCheckedModeBanner: false,
      ),
      error: (error, _) => MaterialApp(
        theme: buildAppTheme(),
        home: BootstrapError(error: error),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

/// Shown while the app is starting up.
class BootstrapSplash extends StatelessWidget {
  const BootstrapSplash({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Sakhi', style: theme.textTheme.headlineLarge),
            const SizedBox(height: 8),
            Text(
              'Your cycle. Your companion. Your control.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

/// Shown when the app's saved data cannot be opened.
/// Offers a retry and a start-fresh path (deletes the local database file).
class BootstrapError extends ConsumerWidget {
  const BootstrapError({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.storage_outlined,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                "Couldn't open your data",
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Sakhi ran into a problem opening your saved data. '
                'You can try again, or start fresh — starting fresh '
                'deletes your local data and begins with an empty app.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => ref.invalidate(appBootstrapProvider),
                child: const Text('Try again'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  // Close the open database BEFORE deleting its file: on
                  // Android, unlinking an open sqlite file leaves the old
                  // handle writing to a ghost inode while a fresh open
                  // creates a new file — a split-brain the next launch
                  // would inherit.
                  try {
                    await ref.read(appDatabaseProvider).close();
                  } catch (_) {
                    // Already closed/broken — that's why we're here.
                  }
                  ref.invalidate(appDatabaseProvider);
                  await deleteAppDatabase();
                  // A true fresh start must not inherit the previous
                  // install's age range — it drives the adolescent guard
                  // for irregular-cycle flags.
                  await saveAgeRange(null);
                  ref.invalidate(ageRangeProvider);
                  ref.invalidate(appBootstrapProvider);
                },
                child: const Text('Start fresh'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
