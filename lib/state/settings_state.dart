/// User preferences. Pure data (no Flutter), so the rules are easy to test.
class SettingsState {
  final bool darkMode;
  final bool haptics;

  /// Master switch for every sound effect.
  final bool sound;

  /// Names of individual sound effects the player turned off (e.g. 'pour').
  /// Stored as "muted" rather than "enabled" so a sound added in a future
  /// update is on by default.
  final Set<String> mutedSfx;

  /// Draws a distinct symbol on every color, so colors never rely on hue alone.
  final bool colorBlind;

  const SettingsState({
    required this.darkMode,
    required this.haptics,
    required this.sound,
    required this.colorBlind,
    this.mutedSfx = const {},
  });

  /// Should the sound effect called [name] play right now?
  bool sfxEnabled(String name) => sound && !mutedSfx.contains(name);

  SettingsState copyWith({
    bool? darkMode,
    bool? haptics,
    bool? sound,
    bool? colorBlind,
    Set<String>? mutedSfx,
  }) => SettingsState(
    darkMode: darkMode ?? this.darkMode,
    haptics: haptics ?? this.haptics,
    sound: sound ?? this.sound,
    colorBlind: colorBlind ?? this.colorBlind,
    mutedSfx: mutedSfx ?? this.mutedSfx,
  );
}
