import '../game/constants.dart';
import '../game/game_logic.dart';

const Object _unset = Object();

/// Everything needed to describe (and save) a game in progress.
class GameState {
  final int level;
  final int moves;

  /// Layers per bottle on this level.
  final int capacity;

  /// Moves a near-perfect player needs (the star target).
  final int par;
  final List<List<int>> bottles;

  /// The board as dealt at the start of the level (for Restart).
  final List<List<int>> initial;

  /// Snapshots before each pour (for Undo).
  final List<List<List<int>>> history;

  /// Currently lifted bottle. Not saved.
  final int? selected;
  final bool extraUsed;

  /// Coins earned by finishing this level. Not saved.
  final int reward;

  /// Date key of the Daily Challenge this board belongs to (0 = a normal level).
  final int daily;

  const GameState({
    required this.level,
    required this.moves,
    required this.capacity,
    required this.par,
    required this.bottles,
    required this.initial,
    required this.history,
    this.selected,
    this.extraUsed = false,
    this.reward = 0,
    this.daily = 0,
  });

  const GameState.empty()
    : level = 1,
      moves = 0,
      capacity = kDefaultCapacity,
      par = 0,
      bottles = const [],
      initial = const [],
      history = const [],
      selected = null,
      extraUsed = false,
      reward = 0,
      daily = 0;

  bool get isDaily => daily != 0;
  bool get hasGame => bottles.isNotEmpty;
  bool get solved => hasGame && allSolved(bottles, capacity);
  int get stars => starsFor(moves, par);

  GameState copyWith({
    int? moves,
    List<List<int>>? bottles,
    List<List<int>>? initial,
    List<List<List<int>>>? history,
    Object? selected = _unset,
    bool? extraUsed,
    int? reward,
  }) => GameState(
    level: level,
    moves: moves ?? this.moves,
    capacity: capacity,
    par: par,
    bottles: bottles ?? this.bottles,
    initial: initial ?? this.initial,
    history: history ?? this.history,
    selected: identical(selected, _unset) ? this.selected : selected as int?,
    extraUsed: extraUsed ?? this.extraUsed,
    reward: reward ?? this.reward,
    daily: daily,
  );

  Map<String, dynamic> toJson() => {
    'level': level,
    'moves': moves,
    'capacity': capacity,
    'par': par,
    'bottles': bottles,
    'initial': initial,
    'history': history,
    'extraUsed': extraUsed,
    'daily': daily,
  };

  static List<List<int>>? _parseBottles(Object? raw, int capacity) {
    if (raw is! List) return null;
    final out = <List<int>>[];
    for (final b in raw) {
      if (b is! List) return null;
      final layer = <int>[];
      for (final c in b) {
        if (c is! int || c < 0 || c >= kMaxColors) return null;
        layer.add(c);
      }
      if (layer.length > capacity) return null;
      out.add(layer);
    }
    return out;
  }

  /// Returns null if the data is missing or corrupt (so a bad save never
  /// crashes the app).
  static GameState? fromJson(Map<String, dynamic> j) {
    try {
      final level = j['level'];
      final moves = j['moves'];
      final capacity = j['capacity'];
      final par = j['par'];
      final rawHistory = j['history'];
      final daily = j['daily'] is int ? j['daily'] as int : 0;
      if (level is! int ||
          moves is! int ||
          capacity is! int ||
          par is! int ||
          rawHistory is! List ||
          (level < 1 && daily == 0) ||
          capacity < 2 ||
          capacity > 8) {
        return null;
      }
      final bottles = _parseBottles(j['bottles'], capacity);
      final initial = _parseBottles(j['initial'], capacity);
      if (bottles == null || initial == null || bottles.isEmpty) return null;
      final history = <List<List<int>>>[];
      for (final h in rawHistory) {
        final p = _parseBottles(h, capacity);
        if (p == null) return null;
        history.add(p);
      }
      return GameState(
        level: level,
        moves: moves,
        capacity: capacity,
        par: par,
        bottles: bottles,
        initial: initial,
        history: history,
        extraUsed: j['extraUsed'] == true,
        daily: daily,
      );
    } catch (_) {
      return null;
    }
  }
}
