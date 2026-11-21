import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// First-launch brand film. Light and dark artboards are provided; the OS
/// brightness picks one. It is skippable and never blocks startup for more
/// than the clip length (~6 s).
class SplashVideoScreen extends StatefulWidget {
  const SplashVideoScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashVideoScreen> createState() => _SplashVideoScreenState();
}

class _SplashVideoScreenState extends State<SplashVideoScreen> {
  VideoPlayerController? _controller;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final asset = dark
        ? 'assets/video/sakhi-splash-vertical-dark-1080x1920.mp4'
        : 'assets/video/sakhi-splash-vertical-light-1080x1920.mp4';
    _controller = VideoPlayerController.asset(asset)
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() {});
        _controller!.setVolume(0);
        _controller!.play();
        _controller!.addListener(_onTick);
      }).catchError((_) {
        // A broken/missing film must never brick startup.
        _finish();
      });
  }

  void _onTick() {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _finished) return;
    if (c.value.duration > Duration.zero &&
        c.value.position >= c.value.duration - const Duration(milliseconds: 80)) {
      _finish();
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce && !_finished) {
      // Reduced motion: go straight to the app, no waiting on a film.
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    }
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (controller != null && controller.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            )
          else
            const Center(
              child: Image(
                image: AssetImage('assets/brand/app_icon.png'),
                width: 120,
                height: 120,
              ),
            ),
          Positioned(
            right: 20,
            bottom: 40,
            child: Semantics(
              button: true,
              label: 'Skip intro',
              child: TextButton(
                onPressed: _finish,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: const Text('Skip'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// In debug/profile (and tests) skip the film so automated checks stay fast;
/// the release APK always plays it.
bool get splashEnabled => kReleaseMode;
