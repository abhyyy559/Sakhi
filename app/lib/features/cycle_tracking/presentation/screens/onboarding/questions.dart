part of '../onboarding_screen.dart';

/// Q1: "What brings you to Sakhi?" — this answer routes the app.
///
/// - Tracking my own cycle → full tracker
/// - Supporting someone I trust → read-only supporter mode
/// - Just looking around → full tracker, no partner prompts, minimal home
///
/// The choice is stored as [UserRole] and can be changed later in Settings.
class _RolePage extends StatelessWidget {
  const _RolePage({
    required this.selected,
    required this.onChanged,
    required this.onNext,
  });

  final UserRole? selected;
  final ValueChanged<UserRole> onChanged;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SakhiDisplay('What brings you\nto Sakhi?', size: 36),
          const SizedBox(height: 10),
          Text(
            'Choose a starting point. You can switch in Settings.',
            style: _bodyText(Theme.of(context)),
          ),
          const SizedBox(height: 28),
          for (final role in UserRole.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ChoiceCard(
                icon: switch (role) {
                  UserRole.tracker => Icons.water_drop_outlined,
                  UserRole.explorer => Icons.auto_stories_outlined,
                  UserRole.supporter => Icons.favorite_border_rounded,
                },
                title: role.label,
                text: role.description,
                selected: selected == role,
                onTap: () => onChanged(role),
              ),
            ),
          const Spacer(),
          _actionArea(
            _primaryButton('Continue', selected == null ? null : onNext),
          ),
        ],
      ),
    );
  }
}

/// Q2: "How do you identify?" — stored on-device only as a demographic
/// field. It never routes and never changes the app's shape.
class _IdentityPage extends StatelessWidget {
  const _IdentityPage({
    required this.selected,
    required this.onChanged,
    required this.onNext,
  });

  final GenderIdentity? selected;
  final ValueChanged<GenderIdentity?> onChanged;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SakhiDisplay('How do you\nidentify?', size: 36),
          const SizedBox(height: 10),
          Text(
            'Stored on this phone only.\n'
            'It never changes what Sakhi shows you.',
            style: _bodyText(Theme.of(context)),
          ),
          const SizedBox(height: 28),
          Wrap(
            alignment: WrapAlignment.start,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final value in GenderIdentity.values)
                ChoiceChip(
                  label: Text(value.label),
                  selected: selected == value,
                  showCheckmark: false,
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: selected == value
                        ? Redesign.rose
                        : Redesign.hairline,
                    width: selected == value ? 1.5 : 1,
                  ),
                  backgroundColor: SakhiColors.card,
                  selectedColor: _roseTint,
                  labelStyle: TextStyle(
                    fontFamily: 'Inter',
                    color: selected == value
                        ? SakhiColors.accentText
                        : Redesign.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                  onSelected: (on) => onChanged(on ? value : null),
                ),
            ],
          ),
          const Spacer(),
          _actionArea(
            _primaryButton('Continue', selected == null ? null : onNext),
          ),
        ],
      ),
    );
  }
}

/// Tappable option card with a selected state, in the privacy-row idiom.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: PopOnTap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? _roseTint : SakhiColors.card,
            borderRadius: BorderRadius.circular(Redesign.radius),
            border: Border.all(
              color: selected ? Redesign.rose : Redesign.hairline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              if (MediaQuery.textScalerOf(context).scale(16) < 22) ...[
                CircleAvatar(
                  backgroundColor: selected ? Redesign.rose : _roseTint,
                  foregroundColor: selected
                      ? Colors.white
                      : SakhiColors.accentText,
                  child: Icon(icon),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Redesign.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: Redesign.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? Redesign.rose : Redesign.hairline,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Padding(
                        padding: EdgeInsets.all(4),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Redesign.rose,
                            shape: BoxShape.circle,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Final onboarding page for supporters: no date picker, no cycle
/// creation — just a welcome into read-only mode.
class _SupporterDonePage extends StatelessWidget {
  const _SupporterDonePage({required this.saving, required this.onStart});

  final bool saving;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(flex: 2),
          const Center(child: _OverlappingCircles()),
          const SizedBox(height: 40),
          SakhiDisplay('Ready when\nthey are.', size: 38),
          const SizedBox(height: 14),
          Text(
            'When they share their cycle with you, it appears in the '
            'Partner tab. Nothing is shared until they choose.',
            textAlign: TextAlign.center,
            style: _bodyText(Theme.of(context)),
          ),
          const Spacer(flex: 2),
          _actionArea(
            _primaryButton(
              'Get started',
              saving ? null : onStart,
              loading: saving,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlappingCircles extends StatelessWidget {
  const _OverlappingCircles();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 12,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Redesign.ink, width: 2),
              ),
            ),
          ),
          Positioned(
            right: 12,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Redesign.rose, width: 2),
              ),
            ),
          ),
          const Positioned(
            top: 0,
            child: SizedBox(
              width: 14,
              height: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Redesign.rose,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SakhiDisplay('Private by design.', size: 38),
          const SizedBox(height: 10),
          Text(
            'Sakhi works without an account and without a cloud.',
            style: _bodyText(Theme.of(context)),
          ),
          const SizedBox(height: 24),
          const _PrivacyRow(
            icon: Icons.person_off_outlined,
            title: 'No account',
            text: 'Nothing ties your logs to an identity.',
          ),
          const _PrivacyRow(
            icon: Icons.cloud_off_outlined,
            title: 'No cloud',
            text: 'Your data stays in this app, on this device.',
          ),
          const _PrivacyRow(
            icon: Icons.visibility_off_outlined,
            title: 'No analytics',
            text: "We can't see what you log. Neither can advertisers.",
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _softBeige,
              borderRadius: BorderRadius.circular(Redesign.radius),
            ),
            child: Text(
              'Your cycle data is encrypted at rest on this device. '
              'Your phone\u2019s lock screen adds another layer of privacy.',
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                // Card is always light (_softBeige): keep dark text in both
                // themes, or dark-mode muted grey washes out on cream.
                color: const Color(0xFF475569),
              ),
            ),
          ),
          const Spacer(),
          _actionArea(_primaryButton('Continue', onNext)),
        ],
      ),
    );
  }
}

class _PrivacyRow extends StatelessWidget {
  const _PrivacyRow({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Redesign.hairline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: _roseTint, shape: BoxShape.circle),
            child: Icon(icon, color: Redesign.rose, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Redesign.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: Redesign.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The one runtime permission Sakhi asks for: notifications.
///
/// Used only for on-device cycle reminders (period due soon, fertile
/// window, gentle log nudges). Everything is computed locally — a
/// notification never carries health data anywhere.
///
/// States handled: already granted, granted on request (auto-continues),
/// denied but askable again, and permanently denied (deep-links to the
/// system Settings page). "Not now" always skips without nagging.
class _DatePage extends StatelessWidget {
  const _DatePage({
    required this.selected,
    required this.saving,
    required this.ageRange,
    required this.onAgeRangeChanged,
    required this.onPickDate,
    required this.onSkip,
    required this.onStart,
  });

  final DateTime? selected;
  final VoidCallback onSkip;
  final bool saving;
  final AgeRange? ageRange;
  final ValueChanged<AgeRange?> onAgeRangeChanged;
  final VoidCallback onPickDate;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return _pageShell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SakhiDisplay('When did your\nlast period start?', size: 34),
          const SizedBox(height: 10),
          Text(
            'Choose the first day of bleeding. If you are unsure, you can add it later.',
            style: _bodyText(Theme.of(context)),
          ),
          const SizedBox(height: 24),
          PopOnTap(
            onTap: onPickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              decoration: BoxDecoration(
                color: SakhiColors.card,
                borderRadius: BorderRadius.circular(Redesign.radius),
                border: Border.all(color: Redesign.rose, width: 1.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start date',
                          style: TextStyle(fontSize: 13, color: Redesign.muted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          selected == null
                              ? 'Choose a date'
                              : DateFormat('d MMM y').format(selected!),
                          style: _display(26),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Redesign.rose,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _AgeRangeCard(selected: ageRange, onChanged: onAgeRangeChanged),
          const Spacer(),
          _actionArea(
            _primaryButton(
              'Begin tracking',
              saving || selected == null ? null : onStart,
              loading: saving,
            ),
          ),
          _secondaryButton('Add a date later', onSkip),
        ],
      ),
    );
  }
}

/// Optional age-range question. Stored on-device only; used solely to tune
/// health insights (e.g. the adolescent guard for irregular-cycle flags).
/// Skipping is the default — the user can answer, change, or clear it.
class _AgeRangeCard extends StatelessWidget {
  const _AgeRangeCard({required this.selected, required this.onChanged});

  final AgeRange? selected;
  final ValueChanged<AgeRange?> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      (AgeRange.under18, 'Under 18'),
      (AgeRange.adult, '18 or older'),
      (AgeRange.undisclosed, 'Prefer not to say'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'How old are you? (optional)',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700, color: Redesign.ink),
        ),
        const SizedBox(height: 4),
        Text(
          'Only used to tune health insights on this device.',
          style: TextStyle(fontSize: 13, color: Redesign.muted),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.start,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (value, label) in options)
              ChoiceChip(
                label: Text(label),
                selected: selected == value,
                showCheckmark: false,
                shape: const StadiumBorder(),
                side: BorderSide(
                  color: selected == value ? Redesign.rose : Redesign.hairline,
                  width: selected == value ? 1.5 : 1,
                ),
                backgroundColor: SakhiColors.card,
                selectedColor: _roseTint,
                labelStyle: TextStyle(
                  fontFamily: 'Inter',
                  color: selected == value
                      ? SakhiColors.accentText
                      : Redesign.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
                onSelected: (on) => onChanged(on ? value : null),
              ),
          ],
        ),
      ],
    );
  }
}
