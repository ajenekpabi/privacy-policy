import '../game/economy.dart';
import '../game/shop_items.dart';

/// Coins plus what the player owns and has equipped.
class WalletState {
  final int coins;
  final Set<String> owned;
  final String background;
  final String bottle;

  const WalletState({
    this.coins = kStartingCoins,
    this.owned = const {kDefaultBackground, kDefaultBottle},
    this.background = kDefaultBackground,
    this.bottle = kDefaultBottle,
  });

  bool owns(String id) => owned.contains(id);

  WalletState copyWith({
    int? coins,
    Set<String>? owned,
    String? background,
    String? bottle,
  }) => WalletState(
    coins: coins ?? this.coins,
    owned: owned ?? this.owned,
    background: background ?? this.background,
    bottle: bottle ?? this.bottle,
  );

  Map<String, dynamic> toJson() => {
    'coins': coins,
    'owned': owned.toList()..sort(),
    'bg': background,
    'bottle': bottle,
  };

  /// Lenient: unknown ids are dropped and the defaults are always owned, so a
  /// damaged or older save can never lock the player out of the basics.
  static WalletState fromJson(Map<String, dynamic> j) {
    final coins = j['coins'];
    final ownedRaw = j['owned'];
    final owned = <String>{kDefaultBackground, kDefaultBottle};
    if (ownedRaw is List) {
      for (final id in ownedRaw) {
        if (id is String && shopItemById(id) != null) owned.add(id);
      }
    }
    String pick(Object? v, ShopKind kind, String fallback) {
      final item = v is String ? shopItemById(v) : null;
      return (item != null && item.kind == kind && owned.contains(item.id))
          ? item.id
          : fallback;
    }

    return WalletState(
      coins: coins is int && coins >= 0 ? coins : kStartingCoins,
      owned: owned,
      background: pick(j['bg'], ShopKind.background, kDefaultBackground),
      bottle: pick(j['bottle'], ShopKind.bottle, kDefaultBottle),
    );
  }
}
