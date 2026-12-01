import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';

import '../game/shop_items.dart';
import 'shared_prefs_provider.dart';
import 'wallet_state.dart';

/// Coins, purchases and equipped cosmetics, saved on every change.
class WalletNotifier extends Notifier<WalletState> {
  static const _key = 'wallet_v1';

  @override
  WalletState build() {
    final raw = ref.read(sharedPrefsProvider).getString(_key);
    if (raw != null) {
      try {
        return WalletState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        log('[wallet] saved wallet was unreadable, starting fresh');
      }
    }
    return const WalletState();
  }

  void earn(int coins) {
    if (coins <= 0) return;
    state = state.copyWith(coins: state.coins + coins);
    _save();
  }

  /// Takes [coins] if the player has them. Returns false (and changes
  /// nothing) otherwise.
  bool trySpend(int coins) {
    if (coins > state.coins) return false;
    state = state.copyWith(coins: state.coins - coins);
    _save();
    return true;
  }

  /// Buys and equips [item]. False if it is already owned or too expensive.
  bool buy(ShopItem item) {
    if (state.owns(item.id) || !trySpend(item.price)) return false;
    state = state.copyWith(owned: {...state.owned, item.id});
    equip(item);
    return true;
  }

  void equip(ShopItem item) {
    if (!state.owns(item.id)) return;
    state = item.kind == ShopKind.background
        ? state.copyWith(background: item.id)
        : state.copyWith(bottle: item.id);
    _save();
  }

  void reset() {
    state = const WalletState();
    ref.read(sharedPrefsProvider).remove(_key);
  }

  void _save() {
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(state.toJson()));
  }
}

final walletProvider = NotifierProvider<WalletNotifier, WalletState>(
  WalletNotifier.new,
);
