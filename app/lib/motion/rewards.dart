import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'feedback.dart';
import 'sakhi_lottie.dart';

enum Reward {
  stepRose,
  stepGreen,
  stepOrange,
  stepLavender,
  pageTear,
  privacyLock,
  bellRing,
  allSet,
  logSaved,
  inkBloom,
}

const _asset = <Reward, String>{
  Reward.stepRose: 'assets/lottie/sakhi-step-reward-rose.json',
  Reward.stepGreen: 'assets/lottie/sakhi-step-reward-green.json',
  Reward.stepOrange: 'assets/lottie/sakhi-step-reward-orange.json',
  Reward.stepLavender: 'assets/lottie/sakhi-step-reward-lavender.json',
  Reward.pageTear: 'assets/lottie/sakhi-page-tear.json',
  Reward.privacyLock: 'assets/lottie/sakhi-privacy-lock.json',
  Reward.bellRing: 'assets/lottie/sakhi-bell-ring.json',
  Reward.allSet: 'assets/lottie/sakhi-all-set.json',
  Reward.logSaved: 'assets/lottie/sakhi-log-saved.json',
  Reward.inkBloom: 'assets/lottie/sakhi-ink-bloom.json',
};

/// The app ships exactly three sounds: save chime, tap pop,
/// reminder ring/ding. Every reward moment maps to one of them; anything
/// else would irritate more than help.
const _sfx = <Reward, String>{
  Reward.stepRose: 'pop',
  Reward.stepGreen: 'pop',
  Reward.stepOrange: 'pop',
  Reward.stepLavender: 'pop',
  Reward.pageTear: 'pop',
  Reward.privacyLock: 'ding',
  Reward.bellRing: 'ding',
  Reward.allSet: 'chime',
  Reward.logSaved: 'chime',
  Reward.inkBloom: 'chime',
};

class SakhiRewards {
  /// Plays a reward on top of the app. It never blocks touches.
  /// onMidpoint fires after midpointMs, a good moment to navigate.
  static Future<void> play(
    BuildContext context,
    Reward reward, {
    double size = 280,
    VoidCallback? onMidpoint,
    int midpointMs = 0,
  }) async {
    SakhiFeedback.light();
    // Keep widget/golden tests deterministic: the reward overlay is a release
    // feature only. Tests get the haptic and an immediate midpoint callback.
    if (!kReleaseMode || MediaQuery.disableAnimationsOf(context)) {
      onMidpoint?.call();
      return;
    }
    SakhiFeedback.sfx(_sfx[reward]!);
    if (onMidpoint != null) {
      Future.delayed(Duration(milliseconds: midpointMs), onMidpoint);
    }
    final overlay = Overlay.of(context, rootOverlay: true);
    final done = Completer<void>();
    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Center(
          child: SakhiLottie(
            asset: _asset[reward]!,
            size: size,
            onDone: () {
              if (!done.isCompleted) done.complete();
            },
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      // A missing asset, paused ticker or interrupted route must never
      // strand a save/continue button waiting for decorative feedback.
      await done.future.timeout(const Duration(seconds: 3), onTimeout: () {});
    } finally {
      entry.remove();
      entry.dispose();
    }
  }
}
