import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/achievements.dart';
import '../state/achievements_provider.dart';
import '../state/daily_provider.dart';
import '../state/progress_provider.dart';
import '../state/wallet_provider.dart';

/// Player stats and the list of achievements with their progress.
class TrophiesScreen extends ConsumerWidget {
  const TrophiesScreen({super.key});

  static const _icons = <String, IconData>{
    'first_level': Icons.flag_rounded,
    'levels_10': Icons.local_fire_department_rounded,
    'levels_50': Icons.psychology_rounded,
    'levels_100': Icons.workspace_premium_rounded,
    'stars_30': Icons.star_rounded,
    'stars_150': Icons.stars_rounded,
    'perfect_10': Icons.verified_rounded,
    'boss_3': Icons.shield_rounded,
    'boss_10': Icons.military_tech_rounded,
    'pours_500': Icons.water_drop_rounded,
    'pours_5000': Icons.waves_rounded,
    'daily_first': Icons.today_rounded,
    'daily_10': Icons.event_available_rounded,
    'streak_7': Icons.whatshot_rounded,
    'streak_30': Icons.bolt_rounded,
    'hints_5': Icons.lightbulb_rounded,
    'shop_3': Icons.shopping_bag_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch everything the numbers come from so the screen stays current.
    final ach = ref.watch(achievementsProvider);
    ref.watch(progressProvider);
    ref.watch(dailyProvider);
    ref.watch(walletProvider);
    final snap = ref.read(achievementsProvider.notifier).snapshot();
    final unlockedCount = ach.unlocked.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Trophies')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StatsGrid(snap: snap),
          const SizedBox(height: 20),
          Text(
            'Achievements  $unlockedCount / ${kAchievements.length}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final a in kAchievements)
            _AchievementTile(
              achievement: a,
              progress: a.progress(snap),
              unlocked: ach.unlocked.contains(a.id),
              icon: _icons[a.id] ?? Icons.emoji_events_rounded,
            ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final StatsSnapshot snap;
  const _StatsGrid({required this.snap});

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, int)>[
      (Icons.check_circle_rounded, 'Levels done', snap.levelsCompleted),
      (Icons.star_rounded, 'Stars', snap.totalStars),
      (Icons.verified_rounded, '3-star levels', snap.threeStarLevels),
      (Icons.water_drop_rounded, 'Pours', snap.pours),
      (Icons.whatshot_rounded, 'Best streak', snap.bestStreak),
      (Icons.today_rounded, 'Dailies done', snap.dailyDone),
    ];
    final cs = Theme.of(context).colorScheme;
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.05,
      children: [
        for (final (icon, label, value) in items)
          Container(
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.amber),
                const SizedBox(height: 4),
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final Achievement achievement;
  final int progress;
  final bool unlocked;
  final IconData icon;

  const _AchievementTile({
    required this.achievement,
    required this.progress,
    required this.unlocked,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final a = achievement;
    return Semantics(
      label:
          '${a.title}. ${a.description}. '
          '${unlocked ? 'Unlocked' : 'Progress $progress of ${a.target}'}',
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 5),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: unlocked
                    ? Colors.amber
                    : cs.onSurface.withValues(alpha: 0.12),
                child: Icon(
                  icon,
                  color: unlocked
                      ? Colors.black87
                      : cs.onSurface.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      a.description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (!unlocked) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: LinearProgressIndicator(
                              value: a.target == 0 ? 0 : progress / a.target,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$progress / ${a.target}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              unlocked
                  ? const Icon(Icons.check_circle_rounded, color: Colors.green)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.monetization_on_rounded,
                          color: Colors.amber,
                          size: 18,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${a.reward}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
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
