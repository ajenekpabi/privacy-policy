import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ads/ad_manager.dart';
import '../audio/sound_manager.dart';
import '../game/economy.dart';
import '../game/shop_items.dart';
import '../state/achievements_provider.dart';
import '../state/wallet_provider.dart';
import '../widgets/bottle_painter.dart';

/// Spend coins on backgrounds and bottle styles, or watch a video for coins.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));

  void _watchForCoins(BuildContext context, WidgetRef ref) {
    AdManager.instance.showRewarded(
      onReward: () {
        ref.read(walletProvider.notifier).earn(kVideoCoins);
        ref.read(soundProvider).play(Sfx.coin);
        if (context.mounted) _snack(context, '+$kVideoCoins coins!');
      },
      onUnavailable: () {
        if (context.mounted) {
          _snack(context, 'No video available right now. Try again soon.');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Shop'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: Colors.amber,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${wallet.coins}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Backgrounds'),
              Tab(text: 'Bottles'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: FilledButton.tonalIcon(
                onPressed: () => _watchForCoins(context, ref),
                icon: const Icon(Icons.play_circle_outline),
                label: const Text('Watch a video: +$kVideoCoins coins'),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _ItemGrid(
                    kind: ShopKind.background,
                    onMessage: (m) => _snack(context, m),
                  ),
                  _ItemGrid(
                    kind: ShopKind.bottle,
                    onMessage: (m) => _snack(context, m),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemGrid extends ConsumerWidget {
  final ShopKind kind;
  final void Function(String) onMessage;
  const _ItemGrid({required this.kind, required this.onMessage});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final items = shopItemsOf(kind);
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.78,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        final owned = wallet.owns(item.id);
        final equipped = kind == ShopKind.background
            ? wallet.background == item.id
            : wallet.bottle == item.id;
        return _ItemCard(
          item: item,
          owned: owned,
          equipped: equipped,
          canAfford: wallet.coins >= item.price,
          onPressed: () {
            final w = ref.read(walletProvider.notifier);
            if (owned) {
              w.equip(item);
            } else if (w.buy(item)) {
              ref.read(achievementsProvider.notifier).refresh();
              ref.read(soundProvider).play(Sfx.coin);
              onMessage('${item.name} unlocked!');
            } else {
              onMessage('Not enough coins yet. Finish levels to earn more.');
            }
          },
        );
      },
    );
  }
}

class _ItemCard extends StatelessWidget {
  final ShopItem item;
  final bool owned;
  final bool equipped;
  final bool canAfford;
  final VoidCallback onPressed;

  const _ItemCard({
    required this.item,
    required this.owned,
    required this.equipped,
    required this.canAfford,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        border: equipped ? Border.all(color: Colors.amber, width: 3) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: _Preview(item: item, dark: dark),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Text(
              item.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: SizedBox(
              width: double.infinity,
              child: equipped
                  ? const FilledButton(onPressed: null, child: Text('Equipped'))
                  : owned
                  ? FilledButton.tonal(
                      onPressed: onPressed,
                      child: const Text('Equip'),
                    )
                  : FilledButton.icon(
                      onPressed: onPressed,
                      icon: const Icon(Icons.monetization_on_rounded, size: 18),
                      label: Text('${item.price}'),
                      style: canAfford
                          ? null
                          : FilledButton.styleFrom(
                              backgroundColor: cs.onSurface.withValues(
                                alpha: 0.18,
                              ),
                              foregroundColor: cs.onSurface.withValues(
                                alpha: 0.7,
                              ),
                            ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  final ShopItem item;
  final bool dark;
  const _Preview({required this.item, required this.dark});

  @override
  Widget build(BuildContext context) {
    if (item.kind == ShopKind.background) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [for (final c in (dark ? item.dark : item.light)) Color(c)],
          ),
        ),
        child: const SizedBox.expand(),
      );
    }
    // bottle preview: three sample bottles drawn in this style
    final style = bottleStyleFromId(item.id);
    final outline = bottleOutlineFor(context, style);
    const samples = <List<int>>[
      [0, 6, 2, 0],
      [4, 4, 4, 4],
      [9, 1, 5],
    ];
    return Container(
      color: Colors.black.withValues(alpha: dark ? 0.25 : 0.06),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < samples.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: SizedBox(
                    width: kBottleW * 0.8,
                    height: bottleHeightFor(4) * 0.8,
                    child: CustomPaint(
                      painter: BottlePainter(
                        samples[i],
                        i == 1,
                        capT: i == 1 ? 1 : 0,
                        glass: outline,
                        style: style,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
