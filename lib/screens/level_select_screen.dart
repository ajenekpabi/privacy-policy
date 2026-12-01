import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/level_spec.dart';
import '../state/game_provider.dart';
import '../state/progress_provider.dart';
import '../widgets/app_background.dart';
import 'game_screen.dart';

/// Chapters of 10 levels. Levels unlock one after another; finished levels can
/// be replayed to improve the star rating.
class LevelSelectScreen extends ConsumerStatefulWidget {
  const LevelSelectScreen({super.key});
  @override
  ConsumerState<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends ConsumerState<LevelSelectScreen> {
  static const _chapterHeight =
      262.0; // approx: used to scroll to the current chapter
  late final ScrollController _scroll;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final unlocked = ref.read(progressProvider).unlocked;
    _scroll = ScrollController(
      initialScrollOffset: (chapterOf(unlocked) - 1) * _chapterHeight,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open(int level) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await ref.read(gameProvider.notifier).playLevel(level);
      if (!mounted) return;
      setState(() => _loading = false);
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const GameScreen()));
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
    final progress = ref.watch(progressProvider);
    final unlocked = progress.unlocked;
    final chapters =
        chapterOf(unlocked) + 1; // current chapter + a locked teaser

    return Scaffold(
      appBar: AppBar(
        title: const Text('Levels'),
        backgroundColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  '${progress.totalStars}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
      extendBodyBehindAppBar: false,
      body: AppBackground(
        child: Stack(
          children: [
            ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: chapters,
              itemBuilder: (context, i) => _Chapter(
                chapter: i + 1,
                unlocked: unlocked,
                starsOf: progress.starsOf,
                onOpen: _open,
              ),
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
    );
  }
}

class _Chapter extends StatelessWidget {
  final int chapter;
  final int unlocked;
  final int Function(int level) starsOf;
  final Future<void> Function(int level) onOpen;

  const _Chapter({
    required this.chapter,
    required this.unlocked,
    required this.starsOf,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final first = (chapter - 1) * kLevelsPerChapter + 1;
    var earned = 0;
    for (var l = first; l < first + kLevelsPerChapter; l++) {
      earned += starsOf(l);
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Chapter $chapter',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Colors.amber,
                      size: 18,
                    ),
                    const SizedBox(width: 2),
                    Text('$earned / ${kLevelsPerChapter * 3}'),
                  ],
                ),
              ],
            ),
          ),
          GridView.count(
            crossAxisCount: 5,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.82,
            children: [
              for (var l = first; l < first + kLevelsPerChapter; l++)
                _LevelTile(
                  level: l,
                  locked: l > unlocked,
                  current: l == unlocked,
                  stars: starsOf(l),
                  onTap: () => onOpen(l),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  final int level;
  final bool locked;
  final bool current;
  final int stars;
  final VoidCallback onTap;

  const _LevelTile({
    required this.level,
    required this.locked,
    required this.current,
    required this.stars,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final boss = isBossLevel(level);
    final bg = locked
        ? cs.onSurface.withValues(alpha: 0.10)
        : (boss ? Colors.deepOrange : cs.primary);
    final fg = locked ? cs.onSurface.withValues(alpha: 0.45) : Colors.white;

    return Semantics(
      button: !locked,
      label: locked
          ? 'Level $level, locked'
          : 'Level $level, $stars of 3 stars${boss ? ', boss level' : ''}',
      child: GestureDetector(
        onTap: locked ? null : onTap,
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: current ? Border.all(color: Colors.amber, width: 3) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (locked)
                Icon(Icons.lock_rounded, color: fg, size: 22)
              else if (boss)
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              Text(
                '$level',
                style: TextStyle(
                  color: fg,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (!locked)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Icon(
                        i < stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 14,
                        color: i < stars ? Colors.amber : Colors.white54,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
