import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';

import 'settings_state.dart';
import 'shared_prefs_provider.dart';

export 'settings_state.dart';

class SettingsNotifier extends Notifier<SettingsState> {
  static const _kDark = 'settings_dark_mode';
  static const _kHaptics = 'settings_haptics';
  static const _kSound = 'settings_sound';
  static const _kColorBlind = 'settings_color_blind';
  static const _kMutedSfx = 'settings_muted_sfx';

  @override
  SettingsState build() {
    final p = ref.read(sharedPrefsProvider);
    return SettingsState(
      darkMode: p.getBool(_kDark) ?? true,
      haptics: p.getBool(_kHaptics) ?? true,
      sound: p.getBool(_kSound) ?? true,
      colorBlind: p.getBool(_kColorBlind) ?? false,
      mutedSfx: (p.getStringList(_kMutedSfx) ?? const <String>[]).toSet(),
    );
  }

  void setDarkMode(bool value) {
    state = state.copyWith(darkMode: value);
    ref
        .read(sharedPrefsProvider)
        .setBool(_kDark, value)
        .then((ok) => log('[settings] dark mode=$value saved: $ok'));
  }

  void setHaptics(bool value) {
    state = state.copyWith(haptics: value);
    ref
        .read(sharedPrefsProvider)
        .setBool(_kHaptics, value)
        .then((ok) => log('[settings] haptics=$value saved: $ok'));
  }

  void setSound(bool value) {
    state = state.copyWith(sound: value);
    ref.read(sharedPrefsProvider).setBool(_kSound, value);
  }

  /// Turns one sound effect on or off (e.g. name 'pour'), leaving the rest.
  void setSfxEnabled(String name, bool enabled) {
    final muted = {...state.mutedSfx};
    enabled ? muted.remove(name) : muted.add(name);
    state = state.copyWith(mutedSfx: muted);
    ref
        .read(sharedPrefsProvider)
        .setStringList(_kMutedSfx, muted.toList()..sort());
  }

  void setColorBlind(bool value) {
    state = state.copyWith(colorBlind: value);
    ref.read(sharedPrefsProvider).setBool(_kColorBlind, value);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
