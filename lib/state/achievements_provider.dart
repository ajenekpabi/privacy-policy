import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/achievements.dart';
import '../log.dart';
import 'achievements_state.dart';
import 'daily_provider.dart';
import 'progress_provider.dart';
import 'shared_prefs_provider.dart';
import 'wallet_provider.dart';

/// Tracks achievements. Most stats are worked out from other providers (stars,
/// wallet, streaks); only pours and hints need their own counters.
class AchievementsNotifier extends Notifier<AchievementsState> {
  static const _key = 'achievements_v1';

  @override
  AchievementsState build() {
    final raw = ref.read(sharedPrefsProvider).getString(_key);
    if (raw != null) {
      try {
        return AchievementsState.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (_) {
        log('[achievements] saved data was unreadable, starting fresh');
      }
    }
    return const AchievementsState();
  }

  void onPour() {
    state = state.copyWith(pours: state.pours + 1);
    _save();
    refresh();
  }

  void onHint() {
    state = state.copyWith(hintsUsed: state.hintsUsed + 1);
    _save();
    refresh();
  }

  /// The current numbers behind every achievement.
  StatsSnapshot snapshot() {
    final progress = ref.read(progressProvider);
    final daily = ref.read(dailyProvider);
    final wallet = ref.read(walletProvider);
    return StatsSnapshot.from(
      stars: progress.stars,
      pours: state.pours,
      hintsUsed: state.hintsUsed,
      dailyDone: daily.totalDone,
      bestStreak: daily.bestStreak,
      // the two defaults every player starts with don't count
      shopItemsOwned: max(0, wallet.owned.length - 2),
    );
  }

  /// Unlocks anything newly earned, pays its coins and queues an announcement.
  void refresh() {
    final fresh = newlyUnlocked(snapshot(), state.unlocked);
    if (fresh.isEmpty) return;
    var coins = 0;
    for (final id in fresh) {
      coins += achievementById(id)?.reward ?? 0;
    }
    ref.read(walletProvider.notifier).earn(coins);
    state = state.copyWith(
      unlocked: {...state.unlocked, ...fresh},
      pending: [...state.pending, ...fresh],
    );
    _save();
  }

  /// Hands over (and clears) the achievements waiting to be announced.
  List<String> takePending() {
    final p = state.pending;
    if (p.isEmpty) return const [];
    state = state.copyWith(pending: const []);
    return p;
  }

  void reset() {
    state = const AchievementsState();
    ref.read(sharedPrefsProvider).remove(_key);
  }

  void _save() {
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(state.toJson()));
  }
}

final achievementsProvider =
    NotifierProvider<AchievementsNotifier, AchievementsState>(
      AchievementsNotifier.new,
    );
