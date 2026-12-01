/// What the player has achieved: stars per level, fewest moves per level and
/// whether the tutorial has been completed. Pure data, easy to test and save.
class ProgressState {
  /// level -> best stars (1..3). Only completed levels are present.
  final Map<int, int> stars;

  /// level -> fewest moves used.
  final Map<int, int> bestMoves;
  final bool tutorialDone;

  const ProgressState({
    this.stars = const {},
    this.bestMoves = const {},
    this.tutorialDone = false,
  });

  /// Highest level completed so far (0 if none).
  int get completed {
    var best = 0;
    for (final l in stars.keys) {
      if (l > best) best = l;
    }
    return best;
  }

  /// Levels unlock one after another.
  int get unlocked => completed + 1;

  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int starsOf(int level) => stars[level] ?? 0;

  ProgressState copyWith({
    Map<int, int>? stars,
    Map<int, int>? bestMoves,
    bool? tutorialDone,
  }) => ProgressState(
    stars: stars ?? this.stars,
    bestMoves: bestMoves ?? this.bestMoves,
    tutorialDone: tutorialDone ?? this.tutorialDone,
  );

  Map<String, dynamic> toJson() => {
    'stars': {for (final e in stars.entries) '${e.key}': e.value},
    'moves': {for (final e in bestMoves.entries) '${e.key}': e.value},
    'tutorial': tutorialDone,
  };

  static Map<int, int>? _parseMap(Object? raw) {
    if (raw is! Map) return null;
    final out = <int, int>{};
    for (final e in raw.entries) {
      final k = int.tryParse('${e.key}');
      final v = e.value;
      if (k == null || k < 1 || v is! int || v < 0) return null;
      out[k] = v;
    }
    return out;
  }

  static ProgressState? fromJson(Map<String, dynamic> j) {
    final stars = _parseMap(j['stars']);
    final moves = _parseMap(j['moves']);
    if (stars == null || moves == null) return null;
    return ProgressState(
      stars: stars,
      bestMoves: moves,
      tutorialDone: j['tutorial'] == true,
    );
  }
}
