import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_info.dart';
import 'game/achievements.dart';
import 'screens/home_screen.dart';
import 'state/achievements_provider.dart';
import 'state/settings_provider.dart';

/// Lets us show messages (like "Achievement unlocked") from anywhere.
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

class ColorSortApp extends ConsumerWidget {
  const ColorSortApp({super.key});

  ThemeData _theme(Brightness b) => ThemeData(
    colorSchemeSeed: Colors.deepPurple,
    useMaterial3: true,
    brightness: b,
  );

  void _announce(List<String> ids) {
    final earned = [for (final id in ids) achievementById(id)]
        .whereType<Achievement>()
        .toList();
    if (earned.isEmpty) return;
    final coins = earned.fold<int>(0, (sum, a) => sum + a.reward);
    final more = earned.length > 1 ? ' (+${earned.length - 1} more)' : '';
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: Colors.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Achievement unlocked: ${earned.first.title}$more  +$coins coins',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(settingsProvider.select((s) => s.darkMode));

    // Announce newly unlocked achievements wherever the player is.
    ref.listen<List<String>>(achievementsProvider.select((a) => a.pending), (
      prev,
      next,
    ) {
      if (next.isEmpty) return;
      _announce(ref.read(achievementsProvider.notifier).takePending());
    });

    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      // Respect the phone's text size, but cap it so layouts never break.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const HomeScreen(),
    );
  }
}
