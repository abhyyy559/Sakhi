import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/branding/loading_logo.dart';
import 'package:sakhi/core/branding/sakhi_wordmark.dart';
import 'package:sakhi/core/branding/splash_video.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/dev/dev_seed.dart';
import 'package:sakhi/core/database/local_data_reset.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/database/encrypted_database.dart';
import 'package:sakhi/core/lock/widgets/app_lock_gate.dart';
import 'package:sakhi/core/notifications/reminder_prefs.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/custom_symptoms.dart';
import 'package:sakhi/core/notifications/reminder_providers.dart';
import 'package:sakhi/core/routing/app_router.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/core/theme/app_theme_controller.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/theme_aware.dart';
import 'package:sakhi/core/utils/stale_temp_files.dart';
import 'package:sakhi/features/settings/health_context.dart';
import 'package:sakhi/features/health_connect/presentation/widgets/health_connect_foreground_sync.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/motion/motion.dart';

/// App bootstrap gate.
///
/// Verifies the database actually opens before the app renders: corruption,
/// file-lock failures, or a lost encryption key land on the retry/start-fresh
/// screen instead of surfacing as a crash at the first query. Also runs the
/// partner-expiry sweep and the stale doctor-report PDF sweep at launch (both
/// idempotent — the partner screen re-reads the stamped state for its renewal
/// prompt).
///
/// The database file is encrypted at rest (SQLCipher v4-compatible via the
/// sqlite3mc build hook) with a per-install key from secure storage — see
/// `lib/core/database/encrypted_database.dart`.
final appBootstrapProvider = FutureProvider<bool>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final partner = ref.watch(partnerRepositoryProvider);
  await db.customSelect('SELECT 1').get();
  if (!ref.mounted) return false;
  await ref.watch(healthContextProvider.notifier).loaded;
  await CustomSymptoms.init();
  await partner.sweepExpired();
  await sweepStaleExports();
  return true;
});

/// Dev-only: seeds four cycles of data once in flagged QA builds. A no-op in
/// every shipped build (the constant is false unless --dart-define is used).
final devSeedGateProvider = FutureProvider<bool>((ref) async {
  if (!devSeedEnabled) return true;
  await seedRandomData(ref);
  return true;
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SakhiFeedback.init();
  await ReminderPrefs.init();
  await appThemeController.load();
  runApp(const LocalDataReset(child: SakhiApp()));
}

class SakhiApp extends ConsumerStatefulWidget {
  const SakhiApp({super.key});

  @override
  ConsumerState<SakhiApp> createState() => _SakhiAppState();
}

class _SakhiAppState extends ConsumerState<SakhiApp> {
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    appThemeController.addListener(_themeChanged);
  }

  void _themeChanged() => setState(() {});

  @override
  void dispose() {
    appThemeController.removeListener(_themeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(calendarClockRefreshProvider);
    // Warm the encrypted DB while the single startup logo animation plays,
    // so there is no SECOND loading screen after it.
    final bootstrap = ref.watch(appBootstrapProvider);
    final seeded = ref.watch(devSeedGateProvider);
    if (seeded.isLoading) {
      return MaterialApp(
        theme: buildAppTheme(),
        darkTheme: buildDarkAppTheme(),
        themeMode: appThemeController.mode,
        debugShowCheckedModeBanner: false,
        home: const BootstrapSplash(),
      );
    }
    // The brand film runs once, only in release builds. Debug/profile and
    // widget tests go straight to the app so automation stays deterministic.
    if (splashEnabled && !_splashDone) {
      return MaterialApp(
        theme: buildAppTheme(),
        darkTheme: buildDarkAppTheme(),
        themeMode: appThemeController.mode,
        debugShowCheckedModeBanner: false,
        home: SplashVideoScreen(
          onDone: () => setState(() => _splashDone = true),
        ),
      );
    }
    return bootstrap.when(
      data: (_) {
        final router = ref.watch(appRouterProvider);
        // Keeps the on-device reminder schedule in sync with cycle data:
        // runs on launch and re-runs whenever predictions change.
        ref.watch(notificationSyncProvider);
        // The lock overlay lives INSIDE MaterialApp (via builder) so it
        // gets Directionality, Theme, Localizations, and a Navigator —
        // LockScreen builds a Scaffold and uses showDialog for PIN reset.
        // HealthConnectForegroundSync sits above the router: it reconciles
        // Health Connect imports on launch and every foreground resume
        // (best-effort, silent, never blocking).
        return MaterialApp.router(
          title: 'Sakhi',
          theme: buildAppTheme(),
          darkTheme: buildDarkAppTheme(),
          themeMode: appThemeController.mode,
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            // System status-bar icons must match the surface: dark icons on
            // cream, light icons on black. Otherwise the clock/battery
            // disappear on partner and log screens.
            final dark = Theme.of(context).brightness == Brightness.dark;
            SakhiColors.brightness = dark ? Brightness.dark : Brightness.light;
            currentBrightness = dark ? Brightness.dark : Brightness.light;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: dark
                  ? const SystemUiOverlayStyle(
                      statusBarBrightness: Brightness.dark,
                      statusBarIconBrightness: Brightness.light,
                      systemNavigationBarColor: Colors.black,
                      systemNavigationBarIconBrightness: Brightness.light,
                    )
                  : const SystemUiOverlayStyle(
                      statusBarBrightness: Brightness.light,
                      statusBarIconBrightness: Brightness.dark,
                      statusBarColor: Colors.transparent,
                      systemNavigationBarColor: Color(0xFFFDF8F5),
                      systemNavigationBarIconBrightness: Brightness.dark,
                    ),
              child: AppLockGate(
                child: HealthConnectForegroundSync(child: child!),
              ),
            );
          },
        );
      },
      loading: () => MaterialApp(
        theme: buildAppTheme(),
        darkTheme: buildDarkAppTheme(),
        themeMode: appThemeController.mode,
        home: const BootstrapSplash(),
        debugShowCheckedModeBanner: false,
      ),
      error: (error, _) => MaterialApp(
        theme: buildAppTheme(),
        darkTheme: buildDarkAppTheme(),
        themeMode: appThemeController.mode,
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
            const SakhiLoadingLogo(),
            const SizedBox(height: 20),
            SakhiWordmark(size: 34),
            const SizedBox(height: 8),
            Text(
              'Your cycle. Your companion. Your control.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when the app's saved data cannot be opened.
/// Offers a retry and a start-fresh path.
///
/// When the failure is a [DatabaseKeyMismatchException] the copy changes:
/// the encryption key for this install no longer unlocks the saved data
/// (key lost, or the file is damaged). The data is unrecoverable by design —
/// the only path is a verified start-fresh that wipes the database files,
/// all preferences, and all secure-storage keys (including the PIN).
class BootstrapError extends ConsumerWidget {
  const BootstrapError({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isKeyLoss = error is DatabaseKeyMismatchException;
    final pendingErase = error is LocalErasurePendingException;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isKeyLoss ? Icons.key_off_outlined : Icons.storage_outlined,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                pendingErase
                    ? 'Finish erasing this device'
                    : isKeyLoss
                    ? "Your data can't be unlocked"
                    : "Couldn't open your data",
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                pendingErase
                    ? 'Your previous erase was interrupted. Finish clearing this device to start again.'
                    : isKeyLoss
                    ? 'This install can no longer unlock your saved data — '
                          'the encryption key was lost or the file is damaged. '
                          'The data cannot be recovered. Starting fresh erases '
                          'everything on this device and begins with an empty app.'
                    : 'Sakhi ran into a problem opening your saved data. '
                          'You can try again, or start fresh — starting fresh '
                          'deletes your local data and begins with an empty app.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (!pendingErase)
                FilledButton(
                  onPressed: () async {
                    // A failed open is cached by drift's LazyDatabase: retrying
                    // against the same keep-alive AppDatabase would rethrow the
                    // original error forever. Drop it first so a transient
                    // lock/I/O failure can actually recover.
                    try {
                      await ref.read(appDatabaseProvider).close();
                    } catch (_) {
                      // Already broken — that's why we're here.
                    }
                    if (!context.mounted) return;
                    ref.invalidate(healthContextProvider);
                    ref.invalidate(appDatabaseProvider);
                    ref.invalidate(appBootstrapProvider);
                  },
                  child: const Text('Try again'),
                ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  if (!pendingErase) {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Erase local data?'),
                        content: const Text(
                          'Your logs, profile, PIN, and partner keys on this device will be permanently removed.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialog, false),
                            child: const Text('Keep data'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialog, true),
                            child: const Text('Erase data'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !context.mounted) return;
                  }
                  await LocalDataReset.erase(context);
                },
                child: Text(pendingErase ? 'Finish erasure' : 'Start fresh'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
