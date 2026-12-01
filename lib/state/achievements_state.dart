/// Which achievements are unlocked, plus the two counters we have to keep
/// ourselves (everything else is worked out from stars, wallet and streaks).
class AchievementsState {
  final Set<String> unlocked;
  final int pours;
  final int hintsUsed;

  /// Newly unlocked ids waiting to be announced to the player. Not saved.
  final List<String> pending;

  const AchievementsState({
    this.unlocked = const {},
    this.pours = 0,
    this.hintsUsed = 0,
    this.pending = const [],
  });

  AchievementsState copyWith({
    Set<String>? unlocked,
    int? pours,
    int? hintsUsed,
    List<String>? pending,
  }) => AchievementsState(
    unlocked: unlocked ?? this.unlocked,
    pours: pours ?? this.pours,
    hintsUsed: hintsUsed ?? this.hintsUsed,
    pending: pending ?? this.pending,
  );

  Map<String, dynamic> toJson() => {
    'unlocked': unlocked.toList()..sort(),
    'pours': pours,
    'hints': hintsUsed,
  };

  static AchievementsState fromJson(Map<String, dynamic> j) {
    int n(Object? v) => (v is int && v >= 0) ? v : 0;
    final raw = j['unlocked'];
    return AchievementsState(
      unlocked: {
        if (raw is List)
          for (final id in raw)
            if (id is String) id,
      },
      pours: n(j['pours']),
      hintsUsed: n(j['hints']),
    );
  }
}
