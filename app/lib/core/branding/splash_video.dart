import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// The optional release splash can always be skipped, even if the native
/// player cannot initialize or stops delivering completion events.
class SplashVideoScreen extends StatefulWidget {
  const SplashVideoScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashVideoScreen> createState() => _SplashVideoScreenState();
}

class _SplashVideoScreenState extends State<SplashVideoScreen> {
  VideoPlayerController? _controller;
  Timer? _deadline;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return;
    }
    if (_controller != null || _finished) return;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final asset = dark
        ? 'assets/video/sakhi-splash-vertical-dark-1080x1920.mp4'
        : 'assets/video/sakhi-splash-vertical-light-1080x1920.mp4';
    final controller = VideoPlayerController.asset(asset);
    _controller = controller;
    // The bundled film runs for about six seconds. A stalled decoder must
    // never keep someone from opening their tracker.
    _deadline = Timer(const Duration(seconds: 8), _finish);
    unawaited(_play(controller));
  }

  Future<void> _play(VideoPlayerController controller) async {
    try {
      await controller.initialize();
      if (!mounted || _finished) return;
      await controller.setVolume(0);
      if (!mounted || _finished) return;
      setState(() {});
      controller.addListener(_onTick);
      await controller.play();
    } catch (_) {
      _finish();
    }
  }

  void _onTick() {
    final value = _controller?.value;
    if (value != null && (value.hasError || value.isCompleted)) _finish();
  }

  void _finish() {
    if (!mounted || _finished) return;
    _finished = true;
    _deadline?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _deadline?.cancel();
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.black87,
                  ),
                  onPressed: _finish,
                  child: const Text('Skip'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Debug/profile builds skip the launch film.
bool get splashEnabled => kReleaseMode;
