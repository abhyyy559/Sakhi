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
  void initState() {
    super.initState();
    if (!kReleaseMode) return;
    _controller = VideoPlayerController.asset(
      'assets/video/sakhi-seasons-film-sound.mp4',
    )
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() {});
        _controller!.setVolume(0);
        _controller!.play();
      }).catchError((_) {
        // Broken asset: keep the static orb, never block onboarding.
        if (mounted) setState(() => _controller = null);
      });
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
