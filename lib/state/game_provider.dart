import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/beam.dart';
import '../game/daily.dart';
import '../game/economy.dart';
import '../game/game_logic.dart';
import '../game/level_generator.dart';
import '../game/level_spec.dart';
import '../log.dart';
import 'achievements_provider.dart';
import 'daily_provider.dart';
import 'game_state.dart';
import 'progress_provider.dart';
import 'shared_prefs_provider.dart';
import 'wallet_provider.dart';

enum HintStatus { ok, needCoins, unsolvable }

class HintResult {
  final HintStatus status;
  final Move? move;
  const HintResult(this.status, [this.move]);
}

/// Owns the game in progress: the board, moves, undo history and the saved
/// copy on disk. The screen only handles animation and calls these methods.
///
/// There are two save slots: the normal level in progress, and today's Daily
/// Challenge. Playing the daily never overwrites your level.
///
/// Nothing here needs a network: boards are built on the device.
class GameNotifier extends Notifier<GameState> {
  static const _mainKey = 'saved_game_v2';
  static const _dailyKey = 'saved_daily_v1';
  Future<void>? _busy;

  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  GameState build() {
    final saved = _readSaved(_mainKey);
    // A finished level is recorded in progress; there is nothing to resume.
    if (saved != null && !saved.isDaily && !saved.solved) {
      log('[load] resumed level ${saved.level}, ${saved.moves} moves');
      return saved;
    }
    return const GameState.empty();
  }

  GameState? _readSaved(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      log('[load] could not read $key ($e)');
      return null;
    }
  }

  void _commit(GameState s) {
    state = s;
    final json = jsonEncode(s.toJson());
    _prefs
        .setString(s.isDaily ? _dailyKey : _mainKey, json)
        .then(
          (ok) => log(
            '[save] ${ok ? "OK" : "FAILED"}: '
            '${s.isDaily ? "daily" : "level ${s.level}"}, ${s.moves} moves',
          ),
          onError: (Object e) => log('[save] ERROR: $e'),
        );
  }

  /// Runs one level-loading job at a time. A second request made while one is
  /// running simply waits for it, so callers never see a half-loaded game.
  Future<void> _guard(Future<void> Function() job) {
    final running = _busy;
    if (running != null) return running;
    final f = job().whenComplete(() => _busy = null);
    _busy = f;
    return f;
  }

  // ---- starting games --------------------------------------------------

  /// The level the Play button should continue, if one is in progress.
  int? get resumeLevel {
    if (state.hasGame && !state.isDaily && !state.solved) return state.level;
    final s = _readSaved(_mainKey);
    return (s != null && !s.isDaily && !s.solved) ? s.level : null;
  }

  /// Opens [level]. If that exact level is in progress it is resumed;
  /// otherwise a fresh board is built (in the background) and saved.
  Future<void> playLevel(int level) => _guard(() async {
    if (state.hasGame &&
        !state.isDaily &&
        state.level == level &&
        !state.solved) {
      return;
    }
    final saved = _readSaved(_mainKey);
    if (saved != null &&
        !saved.isDaily &&
        !saved.solved &&
        saved.level == level) {
      state = saved; // coming back from a daily: pick up where you left off
      return;
    }
    final g = await generateLevelAsync(level);
    _commit(
      GameState(
        level: level,
        moves: 0,
        capacity: g.capacity,
        par: g.par,
        bottles: g.bottles,
        initial: copyBottles(g.bottles),
        history: const [],
      ),
    );
  });

  /// Opens the Daily Challenge for [dateKey], resuming it if already started.
  Future<void> playDaily(int dateKey) => _guard(() async {
    if (state.isDaily &&
        state.daily == dateKey &&
        state.hasGame &&
        !state.solved) {
      return;
    }
    final saved = _readSaved(_dailyKey);
    if (saved != null &&
        saved.isDaily &&
        saved.daily == dateKey &&
        !saved.solved) {
      state = saved;
      return;
    }
    final g = await generateDailyAsync(dateKey);
    _commit(
      GameState(
        level: 0,
        daily: dateKey,
        moves: 0,
        capacity: g.capacity,
        par: g.par,
        bottles: g.bottles,
        initial: copyBottles(g.bottles),
        history: const [],
      ),
    );
  });

  Future<void> nextLevel() => playLevel(state.level + 1);

  /// Wipes both saved games (used by "Reset progress").
  void clear() {
    state = const GameState.empty();
    _prefs.remove(_mainKey);
    _prefs.remove(_dailyKey);
  }

  // ---- playing ---------------------------------------------------------

  /// Lifts a bottle (or puts it down with null). Not saved.
  void select(int? index) => state = state.copyWith(selected: index);

  bool pourBottle(int from, int to) {
    final cap = state.capacity;
    final b = copyBottles(state.bottles);
    if (from == to || !canPour(b[from], b[to], cap)) return false;
    pour(b[from], b[to], cap);
    _commit(
      state.copyWith(
        bottles: b,
        history: [...state.history, copyBottles(state.bottles)],
        moves: state.moves + 1,
        selected: null,
      ),
    );
    ref.read(achievementsProvider.notifier).onPour();
    if (state.solved) {
      state.isDaily ? _onDailySolved() : _onSolved();
    }
    return true;
  }

  /// Records the win and pays out coins (only for new stars, so replaying a
  /// level you already aced can't be farmed).
  void _onSolved() {
    final prevStars = ref.read(progressProvider).starsOf(state.level);
    ref
        .read(progressProvider.notifier)
        .recordWin(level: state.level, moves: state.moves, stars: state.stars);
    final reward = coinsForWin(
      prevStars: prevStars,
      newStars: state.stars,
      boss: isBossLevel(state.level),
    );
    ref.read(walletProvider.notifier).earn(reward);
    state = state.copyWith(reward: reward); // for the win dialog; not saved
    ref.read(achievementsProvider.notifier).refresh();
  }

  /// Daily Challenge: extends the streak and pays out, once per day.
  void _onDailySolved() {
    final day = state.daily;
    final firstTime = !ref.read(dailyProvider).doneOn(day);
    var reward = 0;
    if (firstTime) {
      ref.read(dailyProvider.notifier).complete(day);
      reward = dailyCoins(
        streak: ref.read(dailyProvider).streak,
        stars: state.stars,
      );
      ref.read(walletProvider.notifier).earn(reward);
    }
    state = state.copyWith(reward: reward);
    ref.read(achievementsProvider.notifier).refresh();
  }

  /// Finds the best next pour. Costs [kHintCost] coins unless [free] (earned by
  /// watching a video). Nothing is charged if no solution can be found.
  Future<HintResult> requestHint({bool free = false}) async {
    final wallet = ref.read(walletProvider.notifier);
    if (!free && ref.read(walletProvider).coins < kHintCost) {
      return const HintResult(HintStatus.needCoins);
    }
    final move = await hintMoveAsync(state.bottles, state.capacity);
    if (move == null) return const HintResult(HintStatus.unsolvable);
    if (!free && !wallet.trySpend(kHintCost)) {
      return const HintResult(HintStatus.needCoins);
    }
    ref.read(achievementsProvider.notifier).onHint();
    return HintResult(HintStatus.ok, move);
  }

  void undo() {
    if (state.history.isEmpty) return;
    final h = [...state.history];
    final previous = h.removeLast();
    _commit(
      state.copyWith(
        bottles: previous,
        history: h,
        moves: max(0, state.moves - 1),
        selected: null,
      ),
    );
  }

  /// Back to the board as dealt (same board: levels are fixed).
  void restart() {
    if (!state.hasGame) return;
    _commit(
      state.copyWith(
        bottles: copyBottles(state.initial),
        history: const [],
        moves: 0,
        extraUsed: false,
        selected: null,
        reward: 0,
      ),
    );
  }

  /// Adds one empty bottle (earned by watching a rewarded video).
  void addBottle() {
    if (state.extraUsed || !state.hasGame) return;
    _commit(
      state.copyWith(
        bottles: [...copyBottles(state.bottles), <int>[]],
        // keep undo snapshots consistent with the extra bottle
        history: [
          for (final h in state.history) [...copyBottles(h), <int>[]],
        ],
        extraUsed: true,
      ),
    );
  }
}

final gameProvider = NotifierProvider<GameNotifier, GameState>(
  GameNotifier.new,
);
