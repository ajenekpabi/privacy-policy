import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';

import '../state/settings_provider.dart';

/// Every sound effect in the game (files live in assets/sounds/).
enum Sfx { tap, pour, complete, win, hint, coin }

/// Plays short sound effects. It never throws: if audio can't start on some
/// device the game simply stays silent.
class SoundManager {
  final bool Function(Sfx) _enabled;
  final Map<Sfx, AudioPool> _pools = {};
  bool _ready = false;

  SoundManager(this._enabled);

  Future<void> init() async {
    try {
      // Mix with the player's own music instead of pausing it.
      final context = AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
      ).build();
      for (final sfx in Sfx.values) {
        _pools[sfx] = await AudioPool.create(
          source: AssetSource('sounds/${sfx.name}.wav'),
          maxPlayers: sfx == Sfx.tap ? 4 : 2,
          audioContext: context,
        );
      }
      _ready = true;
    } catch (e) {
      log('[sound] could not start audio: $e');
    }
  }

  void play(Sfx sfx, {double volume = 1.0}) {
    if (!_ready || !_enabled(sfx)) return;
    _pools[sfx]?.start(volume: volume).catchError((Object e) {
      log('[sound] ${sfx.name} failed: $e');
      return () async {};
    });
  }

  Future<void> dispose() async {
    _ready = false;
    for (final p in _pools.values) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    _pools.clear();
  }
}

final soundProvider = Provider<SoundManager>((ref) {
  final m = SoundManager(
    (sfx) => ref.read(settingsProvider).sfxEnabled(sfx.name),
  );
  m.init();
  ref.onDispose(m.dispose);
  return m;
});
