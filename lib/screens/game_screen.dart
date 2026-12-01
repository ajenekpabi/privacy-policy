import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ads/ad_manager.dart';
import '../audio/sound_manager.dart';
import '../game/beam.dart';
import '../game/economy.dart';
import '../game/game_logic.dart';
import '../game/level_spec.dart';
import '../game/palette.dart';
import '../state/daily_provider.dart';
import '../state/game_provider.dart';
import '../state/game_state.dart';
import '../state/progress_provider.dart';
import '../state/settings_provider.dart';
import '../state/wallet_provider.dart';
import '../widgets/app_background.dart';
import '../widgets/bottle_painter.dart';
import '../widgets/celebration_pop.dart';
import '../widgets/pulse_highlight.dart';
import '../widgets/win_dialog.dart';

/// Displays the game held by [gameProvider]. This widget only owns the
/// animation bookkeeping (pour, celebration, tutorial hints); all game data
/// lives in the provider and is saved automatically.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});
  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  // animation-only state
  int? pourFrom;
  int? pourTo;
  bool busy = false;
  bool _loading = false; // building the next level
  bool _thinking = false; // working out a hint
  Move? _hint; // the move a purchased hint suggests
  BottleStyle _style = BottleStyle.classic; // equipped bottle look
  bool _symbols = false; // color-blind mode
  Offset? _pourStart;
  Offset? _pourEnd;
  double _pourDir = 1;
  final Set<int> _celebrating = {}; // bottles currently playing the pop
  final Map<int, Offset> _popPos = {}; // where each pop plays (stack coords)
  bool _winPending = false;
  double _s = 1; // current bottle scale (set while laying out the board)

  // tutorial: the next move to suggest, cached per board
  String? _tutKey;
  Move? _tutMove;

  final _stackKey = GlobalKey();
  final _keys = <int, GlobalKey>{};
  GlobalKey _k(int i) => _keys.putIfAbsent(i, () => GlobalKey());

  GameNotifier get _game => ref.read(gameProvider.notifier);
  GameState get _g => ref.read(gameProvider);

  // ---------------------------------------------------------------- helpers

  /// Cancels any pour / celebration in flight (undo, restart, new level).
  void _clearEffects() {
    setState(() {
      pourFrom = null;
      pourTo = null;
      busy = false;
      _loading = false;
      _celebrating.clear();
      _popPos.clear();
      _winPending = false;
      _hint = null;
      _thinking = false;
    });
  }

  void _sfx(Sfx s) => ref.read(soundProvider).play(s);

  /// Light vibration (or a stronger one) if the player has haptics enabled.
  void _tick([bool strong = false]) {
    if (!ref.read(settingsProvider).haptics) return;
    strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
  }

  bool _tutorialActive(GameState g) =>
      !ref.read(progressProvider).tutorialDone &&
      !g.isDaily &&
      g.level <= 2 &&
      !g.solved;

  /// The move the tutorial wants next (shortest known solution, first step).
  Move? _tutorialMove(GameState g) {
    final key = '${g.level}-${g.moves}-${g.bottles.length}';
    if (key != _tutKey) {
      _tutKey = key;
      _tutMove = solveBeam(g.bottles, g.capacity, width: 8)?.first;
    }
    return _tutMove;
  }

  /// Which bottle the tutorial glows right now (null = none).
  int? _hintBottle(GameState g, bool tutorial) {
    final Move? m = tutorial ? _tutorialMove(g) : _hint;
    if (m == null) return null;
    final sel = g.selected;
    if (sel == null) return m.$1;
    if (sel == m.$1) return m.$2;
    return null;
  }

  // ---------------------------------------------------------------- input

  void _onTapBottle(int i) {
    final g = _g;
    if (busy || _loading || g.solved) return;
    final sel = g.selected;

    // During the tutorial only the suggested taps are accepted.
    if (_tutorialActive(g)) {
      final m = _tutorialMove(g);
      if (m != null) {
        final ok = sel == null
            ? i == m.$1
            : (i == sel || (sel == m.$1 && i == m.$2));
        if (!ok) return;
      }
    }

    if (sel == null) {
      // Complete bottles are locked; only unfinished ones can be picked up.
      if (!bottleDone(g.bottles[i], g.capacity)) {
        _tick();
        _sfx(Sfx.tap);
        _game.select(i);
      }
    } else if (sel == i) {
      _game.select(null);
    } else if (canPour(g.bottles[sel], g.bottles[i], g.capacity)) {
      _doPour(sel, i);
    } else {
      // Not a legal pour: switch selection instead.
      _game.select(bottleDone(g.bottles[i], g.capacity) ? null : i);
    }
  }

  Future<void> _doPour(int a, int b) async {
    _tick();
    _sfx(Sfx.pour);
    final cap = _g.capacity;
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final ra = _k(a).currentContext?.findRenderObject() as RenderBox?;
    final rb = _k(b).currentContext?.findRenderObject() as RenderBox?;
    if (stackBox != null && ra != null && rb != null) {
      final pa = ra.localToGlobal(Offset.zero, ancestor: stackBox);
      final pb = rb.localToGlobal(Offset.zero, ancestor: stackBox);
      final dir = pb.dx >= pa.dx ? 1.0 : -1.0;
      final hs = bottleHeightFor(cap) * _s;
      _pourDir = dir;
      _pourStart = pa + Offset(0, -0.2 * hs); // where the lifted bottle is
      // Park the source up and to the side of the target so its mouth is above it.
      _pourEnd = Offset(pb.dx - dir * 0.30 * hs, pb.dy - 0.36 * hs);
    } else {
      _pourStart = null;
    }
    _game.select(null);
    setState(() {
      busy = true;
      pourFrom = a;
      pourTo = b;
      _hint = null;
    });
    await Future.delayed(const Duration(milliseconds: 720));
    if (!mounted) return;

    _game.pourBottle(a, b); // updates + saves the game (and progress if solved)
    setState(() {
      pourFrom = null;
      pourTo = null;
      busy = false;
    });

    final after = _g;
    if (after.bottles[b].isNotEmpty && bottleDone(after.bottles[b], cap)) {
      _startCelebration(b);
      await Future.delayed(const Duration(milliseconds: 850));
      if (!mounted || !_celebrating.contains(b)) return; // undone / restarted
      setState(() {
        _celebrating.remove(b);
        _popPos.remove(b); // cap drops on now
      });
    }
    if (_celebrating.isEmpty && _g.solved && !_winPending) {
      _winPending = true;
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted && _g.solved) _showWin();
    }
  }

  void _startCelebration(int b) {
    _tick(true);
    _sfx(Sfx.complete);
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final rb = _k(b).currentContext?.findRenderObject() as RenderBox?;
    final pos = (stackBox != null && rb != null)
        ? rb.localToGlobal(Offset.zero, ancestor: stackBox)
        : null;
    setState(() {
      _celebrating.add(b);
      if (pos != null) _popPos[b] = pos;
    });
  }

  void _undo() {
    if (busy || _loading) return;
    _sfx(Sfx.tap);
    _clearEffects();
    _game.undo();
  }

  void _restart() {
    if (busy || _loading) return;
    _sfx(Sfx.tap);
    _clearEffects();
    _game.restart();
  }

  void _addBottle() {
    if (busy || _loading || _g.extraUsed) return;
    AdManager.instance.showRewarded(
      onReward: () {
        if (!mounted) return;
        _game.addBottle();
      },
      onUnavailable: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No video available right now. Try again soon.'),
          ),
        );
      },
    );
  }

  void _showWin() {
    final g = _g;
    _sfx(Sfx.win);
    if (g.reward > 0) {
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted) _sfx(Sfx.coin);
      });
    }
    showWinDialog(
      context,
      level: g.level,
      moves: g.moves,
      par: g.par,
      stars: g.stars,
      reward: g.reward,
      heading: g.isDaily ? 'Daily Challenge complete! 🔥' : null,
      nextLabel: g.isDaily ? 'Done' : 'Next level',
      note: g.isDaily ? _dailyNote(g) : null,
      onDouble: () => _doubleCoins(g.reward),
      onReplay: () {
        _clearEffects();
        _game.restart(); // levels are fixed: same board again
      },
      onNext: () {
        if (g.isDaily) {
          // The daily has no "next": back to the menu (and no interstitial).
          if (mounted) Navigator.of(context).maybePop();
          return;
        }
        // Interstitial (if one is due), then the next level loads.
        AdManager.instance.onLevelCompleted(
          level: g.level,
          onDone: () async {
            if (!mounted) return;
            setState(() => _loading = true);
            try {
              await _game.nextLevel();
            } catch (_) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Couldn't load the next level. Try again."),
                  ),
                );
              }
            }
            if (!mounted) return;
            _clearEffects(); // always clears the loading spinner
          },
        );
      },
    );
  }

  String? _dailyNote(GameState g) {
    final streak = ref.read(dailyProvider).streak;
    if (g.reward == 0) return 'Already completed today. Come back tomorrow!';
    return streak > 1 ? '$streak-day streak!' : 'Streak started!';
  }

  /// Plays a rewarded video; pays the level's coins a second time if watched.
  Future<bool> _doubleCoins(int reward) {
    final done = Completer<bool>();
    AdManager.instance.showRewarded(
      onReward: () {
        if (mounted) {
          ref.read(walletProvider.notifier).earn(reward);
          _sfx(Sfx.coin);
        }
        done.complete(true);
      },
      onUnavailable: () => done.complete(false),
      onSkipped: () => done.complete(false),
    );
    return done.future;
  }

  // ---------------------------------------------------------------- hints

  Future<void> _useHint() async {
    final g = _g;
    if (busy || _loading || _thinking || g.solved) return;
    if (ref.read(walletProvider).coins < kHintCost) {
      _offerFreeHint();
      return;
    }
    await _fetchHint(free: false);
  }

  Future<void> _fetchHint({required bool free}) async {
    setState(() => _thinking = true);
    final r = await _game.requestHint(free: free);
    if (!mounted) return;
    setState(() => _thinking = false);
    switch (r.status) {
      case HintStatus.ok:
        _game.select(null);
        setState(() => _hint = r.move);
        _sfx(Sfx.hint);
      case HintStatus.unsolvable:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "This position can't be solved. Try Undo or Restart.",
            ),
          ),
        );
      case HintStatus.needCoins:
        _offerFreeHint();
    }
  }

  Future<void> _offerFreeHint() async {
    final watch = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Need coins for a hint'),
        content: const Text(
          'A hint costs $kHintCost coins. Watch a short video to get one free?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Watch video'),
          ),
        ],
      ),
    );
    if (watch != true || !mounted) return;
    AdManager.instance.showRewarded(
      onReward: () {
        if (mounted) _fetchHint(free: true);
      },
      onUnavailable: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No video available right now. Try again soon.'),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------- layout

  /// Largest bottle scale (0.5 .. 1.3) at which every bottle fits on screen.
  double _scaleFor(double availW, double availH, int n, int cap) {
    final h = bottleHeightFor(cap);
    for (var s = 1.3; s >= 0.5; s -= 0.05) {
      final w = kBottleW * s;
      final gap = 14 * s;
      final perRow = ((availW + gap) / (w + gap)).floor().clamp(1, n);
      final rows = (n / perRow).ceil();
      final need = rows * h * s + (rows - 1) * 44 * s;
      if (need <= availH) return s;
    }
    return 0.5;
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider);
    final tutorialDone = ref.watch(
      progressProvider.select((p) => p.tutorialDone),
    );
    final tutorial = !tutorialDone && !g.isDaily && g.level <= 2 && !g.solved;
    final hint = _hintBottle(g, tutorial);
    final bottles = g.bottles;
    final stuck =
        !g.solved &&
        !busy &&
        !_loading &&
        _celebrating.isEmpty &&
        !tutorial &&
        !hasAnyMove(bottles, g.capacity);
    final cs = Theme.of(context).colorScheme;
    _symbols = ref.watch(settingsProvider.select((x) => x.colorBlind));
    _style = bottleStyleFromId(
      ref.watch(walletProvider.select((w) => w.bottle)),
    );

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _header(g, cs),
                  if (tutorial) _coachCard(g),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) {
                        _s = _scaleFor(
                          c.maxWidth - 24,
                          c.maxHeight - 52,
                          bottles.length,
                          g.capacity,
                        );
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(12, 40, 12, 12),
                            child: _board(g, hint),
                          ),
                        );
                      },
                    ),
                  ),
                  if (stuck) _stuckBanner(cs),
                  _buttons(g, tutorial),
                  const BannerAdWidget(),
                ],
              ),
              if (_loading)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0x66000000),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(GameState g, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back to menu',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 4),
                if (g.isDaily) ...[
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: Colors.deepOrange,
                    size: 26,
                  ),
                  const SizedBox(width: 2),
                ],
                Flexible(
                  child: Text(
                    g.isDaily ? 'Daily Challenge' : 'Level ${g.level}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: g.isDaily ? 22 : 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (!g.isDaily && isBossLevel(g.level)) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'BOSS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: cs.onSurface.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Moves ${g.moves}  ·  Par ${g.par}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _coachCard(GameState g) {
    final picked = g.selected != null;
    final text = picked
        ? 'Now tap the glowing bottle to pour into it.'
        : 'Tap the glowing bottle to pick it up.';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_rounded, color: Colors.amber),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              g.level == 1
                  ? text
                  : '$text\nYou can only pour onto the same color, or into an empty bottle.',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stuckBanner(ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.block_rounded, color: cs.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No moves left! Undo, restart, or add a bottle.',
              style: TextStyle(
                color: cs.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buttons(GameState g, bool tutorial) {
    final locked = g.solved || _loading;
    final coins = ref.watch(walletProvider.select((w) => w.coins));
    final canAfford = coins >= kHintCost;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ToolButton(
            icon: Icons.undo_rounded,
            label: 'Undo',
            onTap: (g.history.isEmpty || locked) ? null : _undo,
          ),
          _ToolButton(
            icon: Icons.refresh_rounded,
            label: 'Restart',
            onTap: ((g.history.isEmpty && !g.extraUsed) || locked)
                ? null
                : _restart,
          ),
          _ToolButton(
            icon: Icons.lightbulb_rounded,
            label: 'Hint',
            busy: _thinking,
            badgeIcon: canAfford
                ? Icons.monetization_on_rounded
                : Icons.play_circle_fill_rounded,
            badgeText: canAfford ? '$kHintCost' : null,
            onTap: (locked || tutorial || _thinking) ? null : _useHint,
          ),
          _ToolButton(
            icon: Icons.add_circle_outline_rounded,
            label: 'Bottle',
            badgeIcon: Icons.play_circle_fill_rounded,
            onTap: (g.extraUsed || locked) ? null : _addBottle,
          ),
        ],
      ),
    );
  }

  Widget _board(GameState g, int? hint) {
    final bottles = g.bottles;
    final s = _s;
    return Stack(
      key: _stackKey,
      clipBehavior: Clip.none,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14 * s,
          runSpacing: 44 * s,
          children: [
            for (var i = 0; i < bottles.length; i++) _bottle(g, i, hint == i),
          ],
        ),
        if (pourFrom != null &&
            _pourStart != null &&
            pourFrom! < bottles.length)
          _pourOverlay(g),
        for (final e in _popPos.entries)
          if (_celebrating.contains(e.key) &&
              e.key < bottles.length &&
              bottles[e.key].isNotEmpty)
            Positioned(
              left: e.value.dx + kBottleW * s / 2 - 70,
              top: e.value.dy + 10 * s - 70,
              width: 140,
              height: 140,
              child: IgnorePointer(
                child: CelebrationPop(
                  key: ValueKey('pop-${e.key}-${g.moves}'),
                  color: palette[bottles[e.key].first],
                ),
              ),
            ),
      ],
    );
  }

  Widget _bottle(GameState g, int i, bool glow) {
    final s = _s;
    final glass = bottleOutlineFor(context, _style);
    final layers = g.bottles[i];
    final isSel = g.selected == i;
    final hide = pourFrom == i && _pourStart != null; // drawn by the overlay
    final done = layers.isNotEmpty && bottleDone(layers, g.capacity);
    final capped = done && !_celebrating.contains(i); // cap after the pop
    final label =
        'Bottle ${i + 1}, '
        '${layers.isEmpty ? 'empty' : layers.map((c) => kColorNames[c]).join(', ')}'
        '${done && layers.isNotEmpty ? ', complete' : ''}';

    return Semantics(
      button: true,
      selected: isSel,
      label: label,
      child: GestureDetector(
        key: _k(i),
        behavior: HitTestBehavior.opaque,
        onTap: () => _onTapBottle(i),
        child: Opacity(
          opacity: hide ? 0 : 1,
          child: AnimatedSlide(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            offset: isSel ? const Offset(0, -0.2) : Offset.zero,
            child: PulseHighlight(
              active: glow,
              child: SizedBox(
                width: kBottleW * s,
                height: bottleHeightFor(g.capacity) * s,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: capped ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  builder: (context, capT, _) => CustomPaint(
                    painter: BottlePainter(
                      layers,
                      done,
                      capacity: g.capacity,
                      capT: capT,
                      glass: glass,
                      style: _style,
                      symbols: _symbols,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The pouring bottle, drawn above everything: it travels to the target,
  /// then tilts toward it.
  Widget _pourOverlay(GameState g) {
    final from = pourFrom!;
    final s = _s;
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        key: ValueKey('pour-${g.moves}-$from'),
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 700),
        builder: (context, t, child) {
          final move = Curves.easeInOut.transform((t / 0.55).clamp(0.0, 1.0));
          final tilt = Curves.easeInOut.transform(
            ((t - 0.4) / 0.6).clamp(0.0, 1.0),
          );
          return Transform.translate(
            offset: Offset.lerp(_pourStart!, _pourEnd!, move)!,
            child: Transform.rotate(angle: _pourDir * 0.7 * tilt, child: child),
          );
        },
        child: SizedBox(
          width: kBottleW * s,
          height: bottleHeightFor(g.capacity) * s,
          child: CustomPaint(
            painter: BottlePainter(
              g.bottles[from],
              false,
              capacity: g.capacity,
              glass: bottleOutlineFor(context, _style),
              style: _style,
              symbols: _symbols,
            ),
          ),
        ),
      ),
    );
  }
}

/// A small rounded button: icon on top, label below, optional badge
/// (a coin price or a "watch video" icon).
class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final IconData? badgeIcon;
  final String? badgeText;
  final bool busy;
  final VoidCallback? onTap;

  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeIcon,
    this.badgeText,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final fg = enabled
        ? cs.onSecondaryContainer
        : cs.onSurface.withValues(alpha: 0.38);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: enabled
            ? cs.secondaryContainer
            : cs.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            width: 74,
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                busy
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: fg,
                        ),
                      )
                    : Icon(icon, color: fg, size: 24),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(
                  height: 14,
                  child: badgeIcon == null
                      ? null
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              badgeIcon,
                              size: 12,
                              color: enabled ? Colors.amber.shade700 : fg,
                            ),
                            if (badgeText != null) ...[
                              const SizedBox(width: 2),
                              Text(
                                badgeText!,
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
