import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/core/lock/app_lock.dart';

/// Regression tests for the biometric "unlock → immediately relock" loop.
///
/// The system fingerprint sheet sends the app through paused/resumed. Android
/// also reports `resumed` *after* the plugin call returns, so the in-progress
/// flag is already false. With `LockTimeout.immediately` (0s) the old check
/// `away >= 0` was always true, which is the loop users hit.
void main() {
  final now = DateTime(2026, 12, 6, 12);
  bool relock({
    bool wasPaused = true,
    Duration away = Duration.zero,
    LockTimeout timeout = LockTimeout.immediately,
    bool authInProgress = false,
    DateTime? authFinished,
    DateTime? unlockedAt,
  }) {
    return shouldRelockAfterResume(
      wasPaused: wasPaused,
      away: away,
      timeout: timeout,
      authPromptInProgress: authInProgress,
      authPromptFinishedAt: authFinished,
      lastUnlockAt: unlockedAt,
      now: now,
    );
  }

  group('biometric prompt never re-locks', () {
    test('resume right after the prompt finished is ignored', () {
      expect(
        relock(
          away: const Duration(milliseconds: 400),
          authFinished: now.subtract(const Duration(milliseconds: 300)),
        ),
        isFalse,
      );
    });

    test('resume while the prompt is on screen is ignored', () {
      expect(
        relock(away: const Duration(seconds: 8), authInProgress: true),
        isFalse,
      );
    });

    test('resume right after a successful unlock is ignored', () {
      expect(
        relock(
          away: const Duration(seconds: 2),
          unlockedAt: now.subtract(const Duration(milliseconds: 200)),
        ),
        isFalse,
      );
    });
  });

  group('immediately timeout still locks after a real absence', () {
    test('one second away locks', () {
      expect(relock(away: const Duration(seconds: 1)), isTrue);
    });

    test('a sub-second lifecycle blip does not lock', () {
      expect(
        relock(away: const Duration(milliseconds: 300)),
        isFalse,
      );
    });

    test('inactive-only (no paused) never locks', () {
      expect(
        relock(wasPaused: false, away: const Duration(seconds: 30)),
        isFalse,
      );
    });

    test('prompt finished long ago does not create a permanent grace', () {
      expect(
        relock(
          away: const Duration(seconds: 9),
          authFinished: now.subtract(const Duration(seconds: 30)),
        ),
        isTrue,
      );
    });
  });

  group('timed timeouts', () {
    test('under the timeout stays unlocked', () {
      expect(
        relock(
          away: const Duration(seconds: 30),
          timeout: LockTimeout.oneMinute,
        ),
        isFalse,
      );
    });

    test('over the timeout locks', () {
      expect(
        relock(
          away: const Duration(seconds: 61),
          timeout: LockTimeout.oneMinute,
        ),
        isTrue,
      );
    });
  });
}
