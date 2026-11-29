# Sakhi motion: where everything goes

## 1. Setup
1. Copy `assets/` into your Flutter project and `flutter/lib/motion/` into `lib/motion/`.
2. Add the lines from `flutter/pubspec_snippet.yaml`, then `flutter pub get`.
3. `import 'motion/motion.dart';`

## 2. Onboarding: a reward after every step
| Step | Reward | Code |
|---|---|---|
| 1 Welcome | Hero film (video), then page tear | play `assets/video/sakhi-seasons-film-sound.mp4` once on first launch, skippable |
| 2 Role | Rose step reward | `SakhiRewards.play(context, Reward.stepRose)` |
| 3 Identity | Green step reward | `Reward.stepGreen` |
| 4 Privacy | Lock closing | `Reward.privacyLock` |
| 5 Reminders | Bell ringing (or orange reward if they skip) | `Reward.bellRing` / `Reward.stepOrange` |
| 6 Last period | Ink bloom on the chosen date, then lavender reward | `Reward.inkBloom`, `Reward.stepLavender` |
| 7 All set | Four-phase ring and petals | `Reward.allSet` |

Between every step, tear the page while navigating:

```dart
SakhiRewards.play(
  context, Reward.pageTear,
  midpointMs: 250,
  onMidpoint: () => pageController.nextPage(
      duration: SakhiMotion.page, curve: SakhiMotion.signature),
);
```

## 3. Logging
- Chips, moods, buttons: wrap in `PopOnTap(onTap: ...)`.
- Save: `await SakhiRewards.play(context, Reward.logSaved); Navigator.pop(context);`
- Home ring: `CycleRing(day: 12, total: 28, color: ..., trackColor: ..., dotColor: ..., haloColor: ...)`

## 4. Sound and haptics
Sound is off by default. Turn on with `SakhiFeedback.soundOn = true` from a Settings switch. Light haptic fires on every reward.

## 5. Still to build (use the reference videos as the spec)
Mood faces, flow droplet, moon sleep slider, calendar month morph, pairing rings, hormone curve draw. Hand each reference video plus `skills/` to your coding agent.

## 6. Honest notes
- The Dart code was written without a Flutter SDK here, so it has not been compiled. Run it once and fix any version differences.
- The Lottie files were tested in lottie-web. Check them on a real device too.
- The Lottie files have no text (fonts break across devices). Numbers and labels stay in Flutter.
