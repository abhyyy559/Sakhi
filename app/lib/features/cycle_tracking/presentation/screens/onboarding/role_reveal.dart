part of '../onboarding_screen.dart';

/// Only shown after the role and profile choices have been written locally.
/// Keep the message discreet even on a shared phone.
class _RoleReveal extends StatelessWidget {
  const _RoleReveal({required this.role, required this.animation});
  final UserRole role;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final (icon, title) = switch (role) {
      UserRole.tracker => (
        Icons.calendar_today_outlined,
        'Your calendar is ready',
      ),
      UserRole.explorer => (Icons.menu_book_rounded, 'Your guides are ready'),
      UserRole.supporter => (
        Icons.favorite_border_rounded,
        'Your space is ready',
      ),
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  final ring = const Interval(
                    0,
                    .64,
                    curve: Curves.easeOutCubic,
                  ).transform(animation.value);
                  final mark = const Interval(
                    .12,
                    .52,
                    curve: Curves.easeOutCubic,
                  ).transform(animation.value);
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      BrandMark(progress: ring),
                      Opacity(
                        opacity: mark,
                        child: Transform.scale(
                          scale: .72 + .28 * mark,
                          child: child,
                        ),
                      ),
                    ],
                  );
                },
                child: Icon(icon, size: 38, color: SakhiColors.accentText),
              ),
              const SizedBox(height: 24),
              Text(title, textAlign: TextAlign.center, style: _display(33)),
            ],
          ),
        ),
      ),
    );
  }
}
