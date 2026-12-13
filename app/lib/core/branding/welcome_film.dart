import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Supplied seasons film on the Welcome page. Muted, one-shot, skippable.
/// Debug/profile/tests show the static orb instead so automation stays fast.
class WelcomeFilm extends StatefulWidget {
  const WelcomeFilm({super.key, required this.fallback});

  final Widget fallback;

  @override
  State<WelcomeFilm> createState() => _WelcomeFilmState();
}

class _WelcomeFilmState extends State<WelcomeFilm> {
  VideoPlayerController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!kReleaseMode) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller?.dispose();
      _controller = null;
    } else if (_controller == null) {
      final controller = VideoPlayerController.asset(
        'assets/video/sakhi-seasons-film-sound.mp4',
      );
      _controller = controller;
      unawaited(_play(controller));
    }
  }

  Future<void> _play(VideoPlayerController controller) async {
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) return;
      await controller.setVolume(0);
      if (!mounted || _controller != controller) return;
      await controller.play();
      if (mounted && _controller == controller) setState(() {});
    } catch (_) {
      if (mounted && _controller == controller) {
        setState(() => _controller = null);
        await controller.dispose();
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return widget.fallback;
    }
    return Semantics(
      label: 'Onboarding film',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          width: 180,
          height: 180,
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: controller.value.size.width,
              height: controller.value.size.height,
              child: VideoPlayer(controller),
            ),
          ),
        ),
      ),
    );
  }
}
