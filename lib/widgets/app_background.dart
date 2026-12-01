import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/shop_items.dart';
import '../state/wallet_provider.dart';

/// Gradient behind the home and game screens. The colors come from the
/// background theme the player has equipped in the shop (light + dark variants).
class AppBackground extends ConsumerWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final id = ref.watch(walletProvider.select((w) => w.background));
    final item = shopItemById(id) ?? shopItemById(kDefaultBackground)!;
    final colors = [for (final c in (dark ? item.dark : item.light)) Color(c)];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: child,
    );
  }
}
