import 'package:bubble_sort_game/game/beam.dart';
import 'package:bubble_sort_game/game/economy.dart';
import 'package:bubble_sort_game/game/game_logic.dart';
import 'package:bubble_sort_game/game/level_generator.dart';
import 'package:bubble_sort_game/game/shop_items.dart';
import 'package:bubble_sort_game/state/wallet_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('coins', () {
    test('first completion pays per star plus a bonus', () {
      expect(coinsForWin(prevStars: 0, newStars: 1, boss: false), equals(15));
      expect(coinsForWin(prevStars: 0, newStars: 2, boss: false), equals(25));
      expect(coinsForWin(prevStars: 0, newStars: 3, boss: false), equals(35));
    });

    test('boss levels pay double', () {
      expect(coinsForWin(prevStars: 0, newStars: 3, boss: true), equals(70));
    });

    test('replays only pay for improvement (no farming)', () {
      expect(coinsForWin(prevStars: 3, newStars: 3, boss: false), equals(0));
      expect(coinsForWin(prevStars: 2, newStars: 1, boss: false), equals(0));
      expect(coinsForWin(prevStars: 1, newStars: 3, boss: false), equals(20));
    });

    test('a new player can afford a first hint', () {
      expect(kStartingCoins >= kHintCost, isTrue);
    });
  });

  group('shop catalog', () {
    test('ids are unique and defaults are free', () {
      final ids = kShopItems.map((i) => i.id).toList();
      expect(ids.toSet().length, equals(ids.length));
      expect(shopItemById(kDefaultBackground)!.price, equals(0));
      expect(shopItemById(kDefaultBottle)!.price, equals(0));
    });

    test('every background has full gradients for both themes', () {
      for (final i in shopItemsOf(ShopKind.background)) {
        expect(i.dark.length, equals(3));
        expect(i.light.length, equals(3));
      }
    });
  });

  group('wallet saving', () {
    test('round trip keeps coins, purchases and equipment', () {
      const w = WalletState(
        coins: 120,
        owned: {'bg_purple', 'bt_classic', 'bg_ocean', 'bt_neon'},
        background: 'bg_ocean',
        bottle: 'bt_neon',
      );
      final back = WalletState.fromJson(w.toJson());
      expect(back.coins, equals(120));
      expect(back.owned, equals(w.owned));
      expect(back.background, equals('bg_ocean'));
      expect(back.bottle, equals('bt_neon'));
    });

    test('cheating or damaged saves fall back safely', () {
      // equipped item that is not owned, unknown ids, negative coins
      final w = WalletState.fromJson({
        'coins': -5,
        'owned': ['nope'],
        'bg': 'bg_ocean',
        'bottle': 'bt_gold',
      });
      expect(w.coins, equals(kStartingCoins));
      expect(w.background, equals(kDefaultBackground));
      expect(w.bottle, equals(kDefaultBottle));
      expect(w.owns(kDefaultBackground), isTrue);
    });

    test('an empty save gives a fresh wallet', () {
      final w = WalletState.fromJson({});
      expect(w.coins, equals(kStartingCoins));
    });
  });

  group('hints', () {
    test('the hint is a legal move on the current board', () async {
      final g = generateLevel(15);
      final move = await hintMoveAsync(g.bottles, g.capacity);
      expect(move, isNotNull);
      final (from, to) = move!;
      expect(canPour(g.bottles[from], g.bottles[to], g.capacity), isTrue);
    });

    test('following hints solves the level', () async {
      final g = generateLevel(8);
      var b = copyBottles(g.bottles);
      var steps = 0;
      while (!allSolved(b, g.capacity) && steps < 200) {
        final move = await hintMoveAsync(b, g.capacity);
        expect(move, isNotNull);
        pour(b[move!.$1], b[move.$2], g.capacity);
        steps++;
      }
      expect(allSolved(b, g.capacity), isTrue);
      // following hints should cost no more than a bit over par
      expect(steps <= g.par + 3, isTrue);
    });
  });
}
