import 'package:bubble_sort_game/state/settings_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('sound settings', () {
    const base = SettingsState(
      darkMode: true,
      haptics: true,
      sound: true,
      colorBlind: false,
    );

    test('every sound is on by default', () {
      for (final name in ['tap', 'pour', 'complete', 'win', 'hint', 'coin']) {
        expect(base.sfxEnabled(name), isTrue);
      }
    });

    test('muting one sound leaves the others playing', () {
      final s = base.copyWith(mutedSfx: {'pour'});
      expect(s.sfxEnabled('pour'), isFalse);
      expect(s.sfxEnabled('tap'), isTrue);
      expect(s.sfxEnabled('win'), isTrue);
    });

    test('the master switch silences everything, and remembers the individual choices', () {
      final off = base.copyWith(sound: false, mutedSfx: {'pour'});
      expect(off.sfxEnabled('tap'), isFalse);
      expect(off.sfxEnabled('pour'), isFalse);
      // turning the master back on restores exactly what the player had chosen
      final on = off.copyWith(sound: true);
      expect(on.sfxEnabled('tap'), isTrue);
      expect(on.sfxEnabled('pour'), isFalse);
    });

    test('a sound added in a future update is on by default', () {
      final s = base.copyWith(mutedSfx: {'pour'});
      expect(s.sfxEnabled('brand_new_sound'), isTrue);
    });
  });
}
