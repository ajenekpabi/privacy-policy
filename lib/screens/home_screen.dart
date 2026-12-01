import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_info.dart';
import '../audio/sound_manager.dart';
import '../game/constants.dart';
import '../game/daily.dart';
import '../state/daily_provider.dart';
import '../state/game_provider.dart';
import '../state/progress_provider.dart';
import '../state/wallet_provider.dart';
import '../widgets/app_background.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottle_painter.dart';
import 'game_screen.dart';
import 'how_to_play_screen.dart';
import 'level_select_screen.dart';
import 'settings_screen.dart';
import 'trophies_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    ref.read(soundProvider); // starts loading the sound effects
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  /// Resumes the level in progress, or starts the next unfinished level.
  Future<void> _play() async {
    if (_loading) return;
    final level =
        ref.read(gameProvider.notifier).resumeLevel ??
        ref.read(progressProvider).unlocked;
    await _open(() => ref.read(gameProvider.notifier).playLevel(level));
  }

  /// Today's Daily Challenge (the same board for everyone).
  Future<void> _playDaily() async {
    if (_loading) return;
    final today = dateKeyOf(DateTime.now());
    await _open(() => ref.read(gameProvider.notifier).playDaily(today));
  }

  Future<void> _open(Future<void> Function() load) async {
    setState(() => _loading = true);
    try {
      await load();
      if (!mounted) return;
      setState(() => _loading = false);
      _push(const GameScreen());
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't load the level. Try again.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(gameProvider); // rebuild when the saved game changes
    final resumeLevel = ref.read(gameProvider.notifier).resumeLevel;
    final unlocked = ref.watch(progressProvider.select((p) => p.unlocked));
    final daily = ref.watch(dailyProvider);
    final today = dateKeyOf(DateTime.now());
    final stars = ref.watch(progressProvider.select((p) => p.totalStars));
    final coins = ref.watch(walletProvider.select((w) => w.coins));
    final resuming = resumeLevel != null;
    final playLevel = resumeLevel ?? unlocked;

    return Scaffold(
      key: _scaffoldKey,
      drawer: const AppDrawer(),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: IconButton(
                      tooltip: 'Menu',
                      icon: const Icon(Icons.menu_rounded, size: 28),
                      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(right: 16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.monetization_on_rounded,
                          color: Colors.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$coins',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (stars > 0) ...[
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.star_rounded,
                            color: Colors.amber,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$stars',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _FloatingBottles(),
                        const SizedBox(height: 28),
                        ShaderMask(
                          shaderCallback: (r) => const LinearGradient(
                            colors: [
                              Color(0xFFFFC107),
                              Color(0xFFFF6F91),
                              Color(0xFF9575CD),
                            ],
                          ).createShader(r),
                          child: const Text(
                            AppInfo.name,
                            style: TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppInfo.tagline,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 36),
                        _MenuButton(
                          icon: Icons.play_arrow_rounded,
                          label: _loading ? 'Loading…' : 'Play',
                          caption: resuming
                              ? 'Resume level $playLevel'
                              : 'Level $playLevel',
                          primary: true,
                          onPressed: _loading ? null : _play,
                        ),
                        const SizedBox(height: 14),
                        _DailyCard(
                          done: daily.doneOn(today),
                          streak: daily.streakOn(today),
                          onTap: _loading ? null : _playDaily,
                        ),
                        const SizedBox(height: 14),
                        _Pair(
                          left: _MenuButton(
                            icon: Icons.grid_view_rounded,
                            label: 'Levels',
                            compact: true,
                            onPressed: () => _push(const LevelSelectScreen()),
                          ),
                          right: _MenuButton(
                            icon: Icons.storefront_rounded,
                            label: 'Shop',
                            compact: true,
                            onPressed: () => _push(const ShopScreen()),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _Pair(
                          left: _MenuButton(
                            icon: Icons.emoji_events_rounded,
                            label: 'Trophies',
                            compact: true,
                            onPressed: () => _push(const TrophiesScreen()),
                          ),
                          right: _MenuButton(
                            icon: Icons.help_outline_rounded,
                            label: 'How to Play',
                            compact: true,
                            onPressed: () => _push(const HowToPlayScreen()),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _MenuButton(
                          icon: Icons.settings_rounded,
                          label: 'Settings',
                          onPressed: () => _push(const SettingsScreen()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'v${AppInfo.version}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? caption;
  final bool primary;
  final bool compact;
  final VoidCallback? onPressed;

  const _MenuButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.caption,
    this.primary = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = Text(
      label,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: compact ? 14 : 17,
        fontWeight: FontWeight.w700,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: compact ? 134 : 280,
          height: compact ? 48 : 56,
          child: primary
              ? FilledButton.icon(
                  onPressed: onPressed,
                  icon: Icon(icon),
                  label: child,
                )
              : FilledButton.tonalIcon(
                  onPressed: onPressed,
                  icon: Icon(icon),
                  label: child,
                ),
        ),
        if (caption != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(caption!, style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    );
  }
}

/// Two compact buttons side by side (same total width as a full button).
class _Pair extends StatelessWidget {
  final Widget left, right;
  const _Pair({required this.left, required this.right});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 280,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [left, right],
    ),
  );
}

/// Today's challenge, with the current streak.
class _DailyCard extends StatelessWidget {
  final bool done;
  final int streak;
  final VoidCallback? onTap;
  const _DailyCard({
    required this.done,
    required this.streak,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = done
        ? 'Completed today ✓${streak > 0 ? '  ·  $streak-day streak' : ''}'
        : streak > 0
        ? 'Keep your $streak-day streak alive!'
        : 'A new board every day';
    return Semantics(
      button: true,
      label: 'Daily Challenge. $subtitle',
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 280,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: done
                  ? [const Color(0xFF2E7D32), const Color(0xFF43A047)]
                  : [const Color(0xFFFF7043), const Color(0xFFEC407A)],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    done
                        ? Icons.check_circle_rounded
                        : Icons.local_fire_department_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Daily Challenge',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three gently bobbing sample bottles for the home screen.
class _FloatingBottles extends StatefulWidget {
  const _FloatingBottles();
  @override
  State<_FloatingBottles> createState() => _FloatingBottlesState();
}

class _FloatingBottlesState extends State<_FloatingBottles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  static const _samples = <List<int>>[
    [0, 1, 2, 6],
    [8, 8, 8, 8], // finished + capped
    [3, 2, 4],
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glass = glassColorFor(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _samples.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Transform.translate(
                offset: Offset(0, -8 * sin(2 * pi * (_c.value + i / 3))),
                child: SizedBox(
                  width: kBottleW,
                  height: bottleHeightFor(kDefaultCapacity),
                  child: CustomPaint(
                    painter: BottlePainter(
                      _samples[i],
                      i == 1,
                      capT: i == 1 ? 1 : 0,
                      glass: glass,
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
