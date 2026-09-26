/// The user's relationship to Sakhi, chosen during onboarding
/// ("What brings you to Sakhi?") and stored on-device only.
///
/// Routing is driven by this role — never by [GenderIdentity].
/// - [tracker]: the full Sakhi experience (all existing features).
/// - [supporter]: read-only supporter mode (partner dashboard + settings).
/// - [explorer]: full tracker, no partner prompts, minimal home.
enum UserRole {
  tracker,
  supporter,
  explorer;

  String toStorage() => name;

  /// Unknown or never-set values default to [tracker]: the full
  /// experience is the safe default (existing users upgrading from a
  /// version before roles existed, or onboarding skipped).
  static UserRole fromStorage(String? raw) {
    return UserRole.values.firstWhere(
      (r) => r.name == raw,
      orElse: () => UserRole.tracker,
    );
  }

  String get label => switch (this) {
    UserRole.tracker => 'Tracking my own cycle',
    UserRole.supporter => 'Supporting someone I trust',
    UserRole.explorer => 'Just looking around',
  };

  String get description => switch (this) {
    UserRole.tracker =>
      'The full Sakhi experience: logging, predictions, '
          'insights.',
    UserRole.supporter => 'Read-only. You see only what they choose to share.',
    UserRole.explorer => 'Full tracker, no partner prompts, simpler home.',
  };
}

/// How the user identifies, answered during onboarding
/// ("How do you identify?").
///
/// Stored on-device only as a demographic field. It is never used for
/// routing and never changes the app's shape — the role above does that.
enum GenderIdentity {
  woman,
  man,
  undisclosed;

  String toStorage() => name;

  static GenderIdentity? fromStorage(String? raw) {
    if (raw == null) return null;
    for (final value in GenderIdentity.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  String get label => switch (this) {
    GenderIdentity.woman => 'Woman',
    GenderIdentity.man => 'Man',
    GenderIdentity.undisclosed => 'Prefer not to say',
  };
}
