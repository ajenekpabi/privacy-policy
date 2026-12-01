import 'package:bubble_sort_game/game/beam.dart';
import 'package:bubble_sort_game/game/constants.dart';
import 'package:bubble_sort_game/game/game_logic.dart';
import 'package:bubble_sort_game/game/level_generator.dart';
import 'package:bubble_sort_game/game/level_spec.dart';
import 'package:bubble_sort_game/game/prng.dart';
import 'package:bubble_sort_game/state/game_state.dart';
import 'package:bubble_sort_game/state/progress_state.dart';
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
  group('rules', () {
    test('canPour needs space and a matching top (or an empty bottle)', () {
      expect(canPour([1, 2], [3, 2], 4), isTrue);
      expect(canPour([1, 2], [3, 1], 4), isFalse); // top colors differ
      expect(canPour([1, 2], [], 4), isTrue); // empty target
      expect(canPour([1, 2], [2, 2, 2, 2], 4), isFalse); // target full
      expect(canPour([], [1], 4), isFalse); // nothing to pour
    });

    test('pour moves the whole top run, as far as it fits', () {
      final a = [1, 2, 2, 2];
      final b = [2, 2];
      expect(pour(a, b, 4), equals(2)); // only 2 spaces left
      expect(a, equals([1, 2]));
      expect(b, equals([2, 2, 2, 2]));
    });

    test('a bottle is done when empty or full of one color', () {
      expect(bottleDone([], 4), isTrue);
      expect(bottleDone([3, 3, 3, 3], 4), isTrue);
      expect(bottleDone([3, 3, 3], 4), isFalse);
      expect(bottleDone([3, 3, 2, 3], 4), isFalse);
      expect(bottleDone([3, 3, 3, 3, 3], 5), isTrue); // taller bottles
    });

    test('hasAnyMove spots a dead end', () {
      // tops match (2 and 2): a pour exists
      expect(
        hasAnyMove([
          [1, 2],
          [3, 2],
        ], 4),
        isTrue,
      );
      // tops differ (2 vs 1) and nothing is empty: stuck
      expect(
        hasAnyMove([
          [1, 2],
          [2, 1],
        ], 4),
        isFalse,
      );
      // full bottles, nothing can move
      expect(
        hasAnyMove([
          [1, 2, 1, 2],
          [2, 1, 2, 1],
        ], 4),
        isFalse,
      );
    });

    test('stars: 3 at par, 2 within 35%, otherwise 1', () {
      expect(starsFor(10, 10), equals(3));
      expect(starsFor(8, 10), equals(3));
      expect(starsFor(11, 10), equals(2));
      expect(starsFor(14, 10), equals(2));
      expect(starsFor(15, 10), equals(1));
    });
  });

  group('seeded random', () {
    test('same seed, same numbers', () {
      final a = SeededRng(42), b = SeededRng(42);
      for (var i = 0; i < 50; i++) {
        expect(a.nextInt(1000), equals(b.nextInt(1000)));
      }
    });

    test('shuffle keeps every item', () {
      final list = List<int>.generate(30, (i) => i);
      SeededRng(7).shuffle(list);
      final sorted = List<int>.of(list)..sort();
      expect(sorted, equals(List<int>.generate(30, (i) => i)));
    });
  });

  group('level curve', () {
    test(
      'chapter 1 teaches with few colors; boss levels land on every 10th',
      () {
        expect(specFor(1).colors, equals(2));
        expect(specFor(10).colors, equals(6));
        expect(isBossLevel(10), isTrue);
        expect(isBossLevel(11), isFalse);
        expect(chapterOf(10), equals(1));
        expect(chapterOf(11), equals(2));
      },
    );

    test('every level stays inside the supported limits', () {
      for (var l = 1; l <= 500; l++) {
        final s = specFor(l);
        expect(s.colors >= 2 && s.colors <= kMaxColors, isTrue);
        expect(s.capacity >= 4 && s.capacity <= 6, isTrue);
        expect(s.empties == 1 || s.empties == 2, isTrue);
      }
    });
  });

  group('level generation', () {
    // A spread of levels covering every flavor (intro, boss, tall, tight).
    const sample = [1, 2, 3, 9, 10, 11, 20, 33, 45, 50, 55, 80, 100, 135, 200];

    test('same level number gives the same board', () {
      for (final l in sample) {
        final a = generateLevel(l), b = generateLevel(l);
        expect(a.bottles.toString(), equals(b.bottles.toString()));
        expect(a.par, equals(b.par));
      }
    });

    test(
      'every level is solvable by its own solution and has a fair start',
      () {
        for (final l in sample) {
          final g = generateLevel(l);
          expect(_replays(g), isTrue);
          expect(allSolved(g.bottles, g.capacity), isFalse);
          expect(g.par, greaterThanOrEqualTo(2));
          expect(g.bottles.length, equals(g.spec.colors + g.spec.empties));
          // no bottle starts already finished
          expect(
            g.bottles.any((b) => b.isNotEmpty && bottleDone(b, g.capacity)),
            isFalse,
          );
          // every color appears exactly `capacity` times
          final counts = <int, int>{};
          for (final b in g.bottles) {
            for (final c in b) {
              counts[c] = (counts[c] ?? 0) + 1;
            }
          }
          expect(counts.length, equals(g.spec.colors));
          expect(counts.values.every((n) => n == g.capacity), isTrue);
        }
      },
    );

    test('the beam solver finds a solution for a generated board', () {
      final g = generateLevel(12);
      expect(solveBeam(g.bottles, g.capacity), isNotNull);
    });
  });

  group('saving', () {
    test('a game survives a save / load round trip', () {
      final g = generateLevel(5);
      final s = GameState(
        level: 5,
        moves: 3,
        capacity: g.capacity,
        par: g.par,
        bottles: g.bottles,
        initial: copyBottles(g.bottles),
        history: [copyBottles(g.bottles)],
        extraUsed: true,
      );
      final back = GameState.fromJson(s.toJson())!;
      expect(back.level, equals(5));
      expect(back.moves, equals(3));
      expect(back.par, equals(g.par));
      expect(back.capacity, equals(g.capacity));
      expect(back.bottles.toString(), equals(g.bottles.toString()));
      expect(back.history.length, equals(1));
      expect(back.extraUsed, isTrue);
    });

    test('corrupt saves are rejected instead of crashing', () {
      expect(GameState.fromJson({}), isNull);
      expect(GameState.fromJson({'level': 'x'}), isNull);
      final g = generateLevel(2);
      final bad = GameState(
        level: 2,
        moves: 0,
        capacity: g.capacity,
        par: g.par,
        bottles: [
          [99],
        ], // invalid color id
        initial: g.bottles,
        history: const [],
      );
      expect(GameState.fromJson(bad.toJson()), isNull);
    });

    test('progress: stars, unlocking and save format', () {
      const p = ProgressState(
        stars: {1: 3, 2: 2, 3: 1},
        bestMoves: {1: 4, 2: 9, 3: 12},
        tutorialDone: true,
      );
      expect(p.completed, equals(3));
      expect(p.unlocked, equals(4));
      expect(p.totalStars, equals(6));
      final back = ProgressState.fromJson(p.toJson())!;
      expect(back.stars, equals(p.stars));
      expect(back.bestMoves, equals(p.bestMoves));
      expect(back.tutorialDone, isTrue);
      expect(const ProgressState().unlocked, equals(1));
    });
  });
}
