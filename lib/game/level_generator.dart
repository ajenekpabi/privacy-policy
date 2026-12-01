import 'dart:isolate';

import 'beam.dart';
import 'constants.dart';
import 'daily.dart';
import 'game_logic.dart';
import 'level_spec.dart';
import 'prng.dart';

class GeneratedLevel {
  final LevelSpec spec;

  /// The starting board (bottom -> top layers per bottle).
  final List<List<int>> bottles;

  /// A short known solution. Its length is the level's "par".
  final List<Move> solution;

  const GeneratedLevel(this.spec, this.bottles, this.solution);

  int get par => solution.length;
  int get capacity => spec.capacity;
}

int _seed(int level, int attempt) =>
    (level * 7919 + attempt * 104729 + 12345) * 2654435761 % 2147483646;

/// Deterministically builds level [level]: the same number gives the same
/// board for every player, on every phone, in every app version.
///
/// A candidate board is dealt from a seeded generator, then checked with the
/// solver: it must be solvable, must not start with finished bottles, and must
/// need a few moves. The first candidate that passes is the level.
GeneratedLevel generateLevel(int level) =>
    generateFromSpec(specFor(level), level);

/// Builds a board for any [spec]. [seedKey] makes it repeatable: the same
/// spec and key always give the same board.
GeneratedLevel generateFromSpec(LevelSpec spec, int seedKey) {
  var current = spec;
  for (var round = 0; round < 3; round++) {
    final found = _search(current, seedKey, round);
    if (found != null) return found;
    // Extremely unlikely: loosen the level (spare bottle) and try again.
    current = LevelSpec(
      level: spec.level,
      colors: current.colors,
      empties: 2,
      capacity: current.capacity,
      mix: current.mix,
    );
  }
  // Last resort so the player is never blocked: a simple, always-solvable board.
  final fallback = LevelSpec(
    level: spec.level,
    colors: 3,
    empties: 2,
    capacity: kDefaultCapacity,
    mix: 1.0,
  );
  return _search(fallback, seedKey, 9, minPar: 1)!;
}

/// Today's challenge board. Same date, same board, for every player.
GeneratedLevel generateDaily(int dateKey) =>
    generateFromSpec(dailySpec(dateKey), dailySeedKey(dateKey));

GeneratedLevel? _search(LevelSpec spec, int level, int round, {int? minPar}) {
  final need = minPar ?? (spec.colors + 1);
  for (var attempt = 0; attempt < 600; attempt++) {
    final rng = SeededRng(_seed(level, round * 1000 + attempt));
    final board = _deal(spec, rng);
    if (allSolved(board, spec.capacity)) continue;
    if (board.any((b) => b.isNotEmpty && bottleDone(b, spec.capacity)))
      continue;
    final solution = solveBeam(board, spec.capacity);
    if (solution == null || solution.length < need) continue;
    return GeneratedLevel(spec, board, solution);
  }
  return null;
}

/// Starts from the solved board and swaps layers around. mix >= 1 gives a full
/// shuffle; smaller values do fewer swaps, leaving the board closer to sorted.
List<List<int>> _deal(LevelSpec spec, SeededRng rng) {
  final cap = spec.capacity;
  final board = <List<int>>[
    for (var c = 0; c < spec.colors; c++)
      List<int>.filled(cap, c, growable: true),
    for (var e = 0; e < spec.empties; e++) <int>[],
  ];
  if (spec.mix >= 1.0) {
    final flat = <int>[for (final b in board) ...b];
    rng.shuffle(flat);
    for (var i = 0; i < spec.colors; i++) {
      board[i] = flat.sublist(i * cap, (i + 1) * cap);
    }
    return board;
  }
  final swaps = (spec.layers * spec.mix * 1.2).round().clamp(1, 1000);
  var done = 0, guard = swaps * 50;
  while (done < swaps && guard-- > 0) {
    final a = rng.nextInt(spec.colors), b = rng.nextInt(spec.colors);
    if (a == b) continue;
    final i = rng.nextInt(cap), j = rng.nextInt(cap);
    final t = board[a][i];
    board[a][i] = board[b][j];
    board[b][j] = t;
    done++;
  }
  return board;
}

/// Runs [job] in a background isolate so the game never stutters while a big
/// board is built. If isolates are unavailable for any reason, it simply runs
/// on the main thread instead: the game must always be able to start a level,
/// with or without a network.
Future<GeneratedLevel> _inBackground(GeneratedLevel Function() job) async {
  try {
    return await Isolate.run(job);
  } catch (_) {
    return job();
  }
}

Future<GeneratedLevel> generateLevelAsync(int level) =>
    _inBackground(() => generateLevel(level));

Future<GeneratedLevel> generateDailyAsync(int dateKey) =>
    _inBackground(() => generateDaily(dateKey));
