import '../game/daily.dart';

/// Streak and history for the Daily Challenge.
class DailyState {
  /// Date key of the last day that was completed (0 = never).
  final int lastDone;

  /// Streak ending on [lastDone].
  final int streak;
  final int bestStreak;
  final int totalDone;

  const DailyState({
    this.lastDone = 0,
    this.streak = 0,
    this.bestStreak = 0,
    this.totalDone = 0,
  });

  bool doneOn(int today) => lastDone == today;

  /// The streak as the player should see it on [today]: still alive if they
  /// finished today or yesterday, otherwise it has been broken.
  int streakOn(int today) =>
      (lastDone == today || lastDone == previousDateKey(today)) ? streak : 0;

  /// The state after finishing the challenge of [day]. Finishing the same day
  /// twice changes nothing.
  DailyState completed(int day) {
    if (lastDone == day) return this;
    final alive = lastDone == previousDateKey(day);
    final next = alive ? streak + 1 : 1;
    return DailyState(
      lastDone: day,
      streak: next,
      bestStreak: next > bestStreak ? next : bestStreak,
      totalDone: totalDone + 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'last': lastDone,
    'streak': streak,
    'best': bestStreak,
    'total': totalDone,
  };

  static DailyState fromJson(Map<String, dynamic> j) {
    int n(Object? v) => (v is int && v >= 0) ? v : 0;
    return DailyState(
      lastDone: n(j['last']),
      streak: n(j['streak']),
      bestStreak: n(j['best']),
      totalDone: n(j['total']),
    );
  }
}
