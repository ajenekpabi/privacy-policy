import 'package:flutter/material.dart';

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  static const _steps = <(IconData, String, String)>[
    (
      Icons.touch_app_rounded,
      'Pick up a bottle',
      'Tap a bottle that has colors in it. It lifts up to show it is selected.',
    ),
    (
      Icons.water_drop_rounded,
      'Pour it',
      'Tap another bottle to pour the top color into it. Matching layers on top pour together.',
    ),
    (
      Icons.rule_rounded,
      'Follow the rules',
      'You can only pour onto the same color, or into an empty bottle, and only if there is room.',
    ),
    (
      Icons.verified_rounded,
      'Fill every bottle',
      'A bottle full of a single color gets capped and locked. Finish them all to win the level.',
    ),
    (
      Icons.star_rounded,
      'Earn stars',
      'Every level has a par: the fewest moves it takes. Finish at par for 3 stars, close to par for 2. Replay any level to improve.',
    ),
    (
      Icons.local_fire_department_rounded,
      'Daily Challenge',
      'A fresh board every day, the same for everyone. Finish it each day to build a streak and earn bigger coin rewards.',
    ),
    (
      Icons.emoji_events_rounded,
      'Trophies',
      'Unlock achievements as you play. Each one pays coins. See your progress in Trophies.',
    ),
    (
      Icons.monetization_on_rounded,
      'Collect coins',
      'Earn coins for every new star. Spend them on hints, backgrounds and bottle styles in the Shop.',
    ),
    (
      Icons.lightbulb_outline_rounded,
      'Stuck?',
      'Tap Hint to see the best next move (20 coins, or watch a video). Undo and Restart are free, and a video gives an extra empty bottle once per level.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('How to Play')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _steps.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          final (icon, title, text) = _steps[i];
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: cs.primaryContainer,
                foregroundColor: cs.onPrimaryContainer,
                child: Icon(icon),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. $title',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(text),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
