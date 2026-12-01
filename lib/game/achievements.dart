// Pure Dart: the achievement catalog and the rules for unlocking them.

import 'level_spec.dart';

/// Everything achievements are measured from, gathered in one place.
class StatsSnapshot {
  final int levelsCompleted;
  final int threeStarLevels;
  final int totalStars;
  final int bossesBeaten;
  final int pours;
  final int hintsUsed;
  final int dailyDone;
  final int bestStreak;
  final int shopItemsOwned;

  const StatsSnapshot({
    this.levelsCompleted = 0,
    this.threeStarLevels = 0,
    this.totalStars = 0,
    this.bossesBeaten = 0,
    this.pours = 0,
    this.hintsUsed = 0,
    this.dailyDone = 0,
    this.bestStreak = 0,
    this.shopItemsOwned = 0,
  });

  /// Builds a snapshot from the player's per-level stars and other counters.
  factory StatsSnapshot.from({
    required Map<int, int> stars,
    required int pours,
    required int hintsUsed,
    required int dailyDone,
    required int bestStreak,
    required int shopItemsOwned,
  }) {
    var three = 0, total = 0, bosses = 0;
    for (final e in stars.entries) {
      total += e.value;
      if (e.value >= 3) three++;
      if (isBossLevel(e.key)) bosses++;
    }
    return StatsSnapshot(
      levelsCompleted: stars.length,
      threeStarLevels: three,
      totalStars: total,
      bossesBeaten: bosses,
      pours: pours,
      hintsUsed: hintsUsed,
      dailyDone: dailyDone,
      bestStreak: bestStreak,
      shopItemsOwned: shopItemsOwned,
    );
  }
}

class Achievement {
  final String id;
  final String title;
  final String description;

  /// The stat must reach this number.
  final int target;

  /// Coins paid when it unlocks.
  final int reward;
  final int Function(StatsSnapshot) value;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    required this.reward,
    required this.value,
  });

  int progress(StatsSnapshot s) {
    final v = value(s);
    return v > target ? target : v;
  }

  bool isMet(StatsSnapshot s) => value(s) >= target;
}

final List<Achievement> kAchievements = [
  Achievement(
    id: 'first_level',
    title: 'First Steps',
    description: 'Complete a level',
    target: 1,
    reward: 10,
    value: (s) => s.levelsCompleted,
  ),
  Achievement(
    id: 'levels_10',
    title: 'Getting Warm',
    description: 'Complete 10 levels',
    target: 10,
    reward: 25,
    value: (s) => s.levelsCompleted,
  ),
  Achievement(
    id: 'levels_50',
    title: 'Puzzle Pro',
    description: 'Complete 50 levels',
    target: 50,
    reward: 75,
    value: (s) => s.levelsCompleted,
  ),
  Achievement(
    id: 'levels_100',
    title: 'Centurion',
    description: 'Complete 100 levels',
    target: 100,
    reward: 150,
    value: (s) => s.levelsCompleted,
  ),
  Achievement(
    id: 'stars_30',
    title: 'Star Collector',
    description: 'Earn 30 stars',
    target: 30,
    reward: 30,
    value: (s) => s.totalStars,
  ),
  Achievement(
    id: 'stars_150',
    title: 'Star Hoarder',
    description: 'Earn 150 stars',
    target: 150,
    reward: 100,
    value: (s) => s.totalStars,
  ),
  Achievement(
    id: 'perfect_10',
    title: 'Perfectionist',
    description: 'Get 3 stars on 10 levels',
    target: 10,
    reward: 60,
    value: (s) => s.threeStarLevels,
  ),
  Achievement(
    id: 'boss_3',
    title: 'Boss Slayer',
    description: 'Beat 3 boss levels',
    target: 3,
    reward: 50,
    value: (s) => s.bossesBeaten,
  ),
  Achievement(
    id: 'boss_10',
    title: 'Boss Crusher',
    description: 'Beat 10 boss levels',
    target: 10,
    reward: 150,
    value: (s) => s.bossesBeaten,
  ),
  Achievement(
    id: 'pours_500',
    title: 'Pour Master',
    description: 'Make 500 pours',
    target: 500,
    reward: 40,
    value: (s) => s.pours,
  ),
  Achievement(
    id: 'pours_5000',
    title: 'Pour Legend',
    description: 'Make 5,000 pours',
    target: 5000,
    reward: 150,
    value: (s) => s.pours,
  ),
  Achievement(
    id: 'daily_first',
    title: 'Daily Debut',
    description: 'Finish a Daily Challenge',
    target: 1,
    reward: 20,
    value: (s) => s.dailyDone,
  ),
  Achievement(
    id: 'daily_10',
    title: 'Daily Regular',
    description: 'Finish 10 Daily Challenges',
    target: 10,
    reward: 60,
    value: (s) => s.dailyDone,
  ),
  Achievement(
    id: 'streak_7',
    title: 'On a Roll',
    description: 'Reach a 7-day streak',
    target: 7,
    reward: 70,
    value: (s) => s.bestStreak,
  ),
  Achievement(
    id: 'streak_30',
    title: 'Unstoppable',
    description: 'Reach a 30-day streak',
    target: 30,
    reward: 250,
    value: (s) => s.bestStreak,
  ),
  Achievement(
    id: 'hints_5',
    title: 'Helping Hand',
    description: 'Use 5 hints',
    target: 5,
    reward: 15,
    value: (s) => s.hintsUsed,
  ),
  Achievement(
    id: 'shop_3',
    title: 'Shopaholic',
    description: 'Own 3 shop items',
    target: 3,
    reward: 30,
    value: (s) => s.shopItemsOwned,
  ),
];

Achievement? achievementById(String id) {
  for (final a in kAchievements) {
    if (a.id == id) return a;
  }
  return null;
}

/// Ids of achievements that [s] qualifies for but [already] doesn't include.
List<String> newlyUnlocked(StatsSnapshot s, Set<String> already) => [
  for (final a in kAchievements)
    if (!already.contains(a.id) && a.isMet(s)) a.id,
];
