import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';

import 'progress_state.dart';
import 'shared_prefs_provider.dart';

/// Stars, best moves and unlocked levels, saved on every change.
class ProgressNotifier extends Notifier<ProgressState> {
  static const _key = 'progress_v1';

  @override
  ProgressState build() {
    final raw = ref.read(sharedPrefsProvider).getString(_key);
    if (raw != null) {
      try {
        final p = ProgressState.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        if (p != null) return p;
      } catch (_) {
        // corrupt: start fresh
      }
      log('[progress] saved progress was unreadable, starting fresh');
    }
    return const ProgressState();
  }

  void recordWin({required int level, required int moves, required int stars}) {
    final s = {...state.stars};
    final m = {...state.bestMoves};
    if (stars > (s[level] ?? 0)) s[level] = stars;
    final prev = m[level];
    if (prev == null || moves < prev) m[level] = moves;
    state = state.copyWith(
      stars: s,
      bestMoves: m,
      tutorialDone: state.tutorialDone || level >= 2,
    );
    _save();
  }

  void reset() {
    state = const ProgressState();
    ref.read(sharedPrefsProvider).remove(_key);
  }

  void _save() {
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(state.toJson()));
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, ProgressState>(
  ProgressNotifier.new,
);
