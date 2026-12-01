import 'package:bubble_sort_game/game/achievements.dart';
import 'package:bubble_sort_game/game/daily.dart';
import 'package:bubble_sort_game/game/game_logic.dart';
import 'package:bubble_sort_game/game/level_generator.dart';
import 'package:bubble_sort_game/game/level_spec.dart';
import 'package:bubble_sort_game/state/achievements_state.dart';
import 'package:bubble_sort_game/state/daily_state.dart';
import 'package:bubble_sort_game/state/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

bool _replays(GeneratedLevel g) {
  final b = copyBottles(g.bottles);
  for (final (from, to) in g.solution) {
    if (!canPour(b[from], b[to], g.capacity)) return false;
    pour(b[from], b[to], g.capacity);
  }
  return allSolved(b, g.capacity);
}

void main() {
  group('dates', () {
    test('date keys round trip', () {
      expect(dateKeyOf(DateTime(2026, 11, 25)), equals(20261125));
      expect(dateFromKey(20261125).day, equals(25));
    });

    test('the previous day crosses month, year and leap-day borders', () {
      expect(previousDateKey(20261125), equals(20261124));
      expect(previousDateKey(20260301), equals(20260228));
      expect(previousDateKey(20280301), equals(20280229)); // leap year
      expect(previousDateKey(20260101), equals(20251231));
    });

    test('every day of a year has its own seed', () {
      final seeds = <int>{};
      var key = 20260101;
      for (var i = 0; i < 365; i++) {
        seeds.add(dailySeedKey(key));
        key = dateKeyOf(dateFromKey(key).add(const Duration(days: 1)));
        key = dateKeyOf(DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100));
      }
      expect(seeds.length, equals(365));
    });
  });

  group('daily challenge', () {
    test('difficulty follows the week and stays in range', () {
      var key = 20261102; // a Monday
      final colors = <int>[];
      for (var i = 0; i < 7; i++) {
        final spec = dailySpec(key);
        colors.add(spec.colors);
        expect(spec.capacity, equals(i >= 5 ? 5 : 4));
        key = dateKeyOf(
          DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100 + 1),
        );
      }
      expect(colors, equals([5, 6, 7, 7, 8, 8, 9]));
    });

    test('the same day always gives the same, solvable board', () {
      var key = 20261120;
      for (var i = 0; i < 14; i++) {
        final a = generateDaily(key), b = generateDaily(key);
        expect(a.bottles.toString(), equals(b.bottles.toString()));
        expect(_replays(a), isTrue);
        expect(allSolved(a.bottles, a.capacity), isFalse);
        expect(a.par, greaterThanOrEqualTo(2));
        key = dateKeyOf(
          DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100 + 1),
        );
      }
    });

    test('different days give different boards', () {
      final a = generateDaily(20261125), b = generateDaily(20261126);
      expect(a.bottles.toString() == b.bottles.toString(), isFalse);
    });

    test('normal levels are unchanged by the generator refactor', () {
      for (final l in [1, 7, 33, 80]) {
        expect(
          generateLevel(l).bottles.toString(),
          equals(generateFromSpec(specFor(l), l).bottles.toString()),
        );
      }
    });

    test('coins grow with the streak (up to a week) and reward 3 stars', () {
      expect(dailyCoins(streak: 1, stars: 1), equals(30));
      expect(dailyCoins(streak: 2, stars: 1), equals(40));
      expect(dailyCoins(streak: 7, stars: 1), equals(90));
      expect(dailyCoins(streak: 30, stars: 1), equals(90)); // capped
      expect(dailyCoins(streak: 1, stars: 3), equals(40));
    });
  });

  group('streaks', () {
    test('finishing consecutive days builds a streak', () {
      var s = const DailyState();
      s = s.completed(20261123);
      s = s.completed(20261124);
      s = s.completed(20261125);
      expect(s.streak, equals(3));
      expect(s.bestStreak, equals(3));
      expect(s.totalDone, equals(3));
    });

    test('finishing the same day twice does not count twice', () {
      final s = const DailyState().completed(20261125).completed(20261125);
      expect(s.streak, equals(1));
      expect(s.totalDone, equals(1));
    });

    test('missing a day resets the streak but keeps the best', () {
      var s = const DailyState()
          .completed(20261120)
          .completed(20261121)
          .completed(20261122);
      s = s.completed(20261125); // skipped two days
      expect(s.streak, equals(1));
      expect(s.bestStreak, equals(3));
    });

    test(
      'the streak shown is still alive today or yesterday, not after that',
      () {
        final s = const DailyState().completed(20261124);
        expect(s.streakOn(20261124), equals(1));
        expect(s.streakOn(20261125), equals(1)); // can still be extended today
        expect(s.streakOn(20261126), equals(0)); // broken
        expect(s.doneOn(20261124), isTrue);
        expect(s.doneOn(20261125), isFalse);
      },
    );

    test('saving round trip, and damaged data is safe', () {
      final s = const DailyState().completed(20261124).completed(20261125);
      final back = DailyState.fromJson(s.toJson());
      expect(back.streak, equals(2));
      expect(back.lastDone, equals(20261125));
      expect(
        DailyState.fromJson({'streak': 'x', 'last': -4}).streak,
        equals(0),
      );
    });
  });

  group('achievements', () {
    test('ids are unique', () {
      final ids = kAchievements.map((a) => a.id).toList();
      expect(ids.toSet().length, equals(ids.length));
    });

    test('nothing is unlocked for a brand new player', () {
      expect(newlyUnlocked(const StatsSnapshot(), {}), equals(<String>[]));
    });

    test('the snapshot counts levels, stars, perfect levels and bosses', () {
      final s = StatsSnapshot.from(
        stars: {1: 3, 2: 2, 10: 3, 20: 1}, // levels 10 and 20 are bosses
        pours: 40,
        hintsUsed: 2,
        dailyDone: 1,
        bestStreak: 1,
        shopItemsOwned: 0,
      );
      expect(s.levelsCompleted, equals(4));
      expect(s.totalStars, equals(9));
      expect(s.threeStarLevels, equals(2));
      expect(s.bossesBeaten, equals(2));
    });

    test('completing a level unlocks First Steps, and only once', () {
      const s = StatsSnapshot(levelsCompleted: 1);
      expect(newlyUnlocked(s, {}), equals(['first_level']));
      expect(newlyUnlocked(s, {'first_level'}), equals(<String>[]));
    });

    test('several can unlock at the same moment', () {
      const s = StatsSnapshot(levelsCompleted: 10, totalStars: 30, pours: 600);
      final ids = newlyUnlocked(s, {});
      expect(ids.contains('levels_10'), isTrue);
      expect(ids.contains('stars_30'), isTrue);
      expect(ids.contains('pours_500'), isTrue);
      expect(ids.contains('levels_50'), isFalse);
    });

    test('progress never goes past the target', () {
      final a = achievementById('levels_10')!;
      expect(a.progress(const StatsSnapshot(levelsCompleted: 4)), equals(4));
      expect(a.progress(const StatsSnapshot(levelsCompleted: 99)), equals(10));
    });

    test('state saves and restores, ignoring junk', () {
      const s = AchievementsState(
        unlocked: {'first_level', 'hints_5'},
        pours: 12,
        hintsUsed: 5,
      );
      final back = AchievementsState.fromJson(s.toJson());
      expect(back.unlocked, equals(s.unlocked));
      expect(back.pours, equals(12));
      expect(
        AchievementsState.fromJson({'unlocked': 'x', 'pours': -1}).pours,
        equals(0),
      );
    });
  });

  group('saving a daily game', () {
    GameState daily(int level, int day) {
      final g = generateDaily(20261125);
      return GameState(
        level: level,
        daily: day,
        moves: 2,
        capacity: g.capacity,
        par: g.par,
        bottles: g.bottles,
        initial: copyBottles(g.bottles),
        history: const [],
      );
    }

    test('a daily game survives a save / load round trip', () {
      final back = GameState.fromJson(daily(0, 20261125).toJson())!;
      expect(back.isDaily, isTrue);
      expect(back.daily, equals(20261125));
      expect(back.level, equals(0));
    });

    test('level 0 is only valid for a daily board', () {
      expect(GameState.fromJson(daily(0, 0).toJson()), isNull);
      expect(GameState.fromJson(daily(3, 0).toJson())!.isDaily, isFalse);
    });
  });
}
