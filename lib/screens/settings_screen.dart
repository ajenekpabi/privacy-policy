import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ads/consent_manager.dart';
import '../audio/sound_manager.dart';
import '../state/achievements_provider.dart';
import '../state/daily_provider.dart';
import '../state/game_provider.dart';
import '../state/progress_provider.dart';
import '../state/settings_provider.dart';
import '../state/wallet_provider.dart';
import 'about_screen.dart';
import 'how_to_play_screen.dart';
import 'privacy_policy_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Widget _section(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(
      title.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset all progress?'),
        content: const Text(
          'This erases your stars, coins, purchases, trophies, daily streak, unlocked levels and saved games. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    ref.read(progressProvider.notifier).reset();
    ref.read(gameProvider.notifier).clear();
    ref.read(walletProvider.notifier).reset();
    ref.read(dailyProvider.notifier).reset();
    ref.read(achievementsProvider.notifier).reset();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Progress reset')));
    }
  }

  static const _sounds = <(Sfx, IconData, String, String)>[
    (Sfx.tap, Icons.touch_app_rounded, 'Taps', 'Picking up bottles'),
    (
      Sfx.pour,
      Icons.water_drop_rounded,
      'Pouring',
      'Liquid moving between bottles',
    ),
    (
      Sfx.complete,
      Icons.check_circle_rounded,
      'Bottle filled',
      'Chime when a bottle is completed',
    ),
    (
      Sfx.win,
      Icons.emoji_events_rounded,
      'Level complete',
      'Jingle when you finish a level',
    ),
    (Sfx.hint, Icons.lightbulb_rounded, 'Hints', 'Chime when a hint appears'),
    (
      Sfx.coin,
      Icons.monetization_on_rounded,
      'Coins',
      'Sound when you earn or spend coins',
    ),
  ];

  /// One sound's own switch. Greyed out (but still visible) while the master
  /// switch is off; turning one on plays it once so you can hear what it is.
  Widget _sfxTile(
    WidgetRef ref,
    SettingsState s,
    (Sfx, IconData, String, String) d,
  ) {
    final (sfx, icon, title, subtitle) = d;
    final settings = ref.read(settingsProvider.notifier);
    return SwitchListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 40, right: 16),
      secondary: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      value: !s.mutedSfx.contains(sfx.name),
      onChanged: s.sound
          ? (on) {
              settings.setSfxEnabled(sfx.name, on);
              if (on) ref.read(soundProvider).play(sfx);
            }
          : null,
    );
  }

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final settings = ref.read(settingsProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _section(context, 'Appearance'),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_rounded),
            title: const Text('Dark mode'),
            subtitle: const Text('Switch between dark and light themes'),
            value: s.darkMode,
            onChanged: settings.setDarkMode,
          ),
          _section(context, 'Sound'),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_rounded),
            title: const Text('Sound effects'),
            subtitle: const Text('Master switch for all sounds'),
            value: s.sound,
            onChanged: settings.setSound,
          ),
          for (final d in _sounds) _sfxTile(ref, s, d),
          _section(context, 'Gameplay'),
          SwitchListTile(
            secondary: const Icon(Icons.visibility_rounded),
            title: const Text('Color-blind mode'),
            subtitle: const Text('Show a different symbol on every color'),
            value: s.colorBlind,
            onChanged: settings.setColorBlind,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.vibration_rounded),
            title: const Text('Haptic feedback'),
            subtitle: const Text(
              'Gentle vibration when you tap, pour and finish',
            ),
            value: s.haptics,
            onChanged: settings.setHaptics,
          ),
          _section(context, 'Data'),
          ListTile(
            leading: const Icon(Icons.restart_alt_rounded),
            title: const Text('Reset progress'),
            subtitle: const Text(
              'Erase stars, coins, purchases, trophies and saved games',
            ),
            onTap: () => _confirmReset(context, ref),
          ),
          _section(context, 'Help & legal'),
          // Shown only where the law requires a way to change ad choices.
          FutureBuilder<bool>(
            future: ConsentManager.instance.privacyOptionsRequired(),
            builder: (context, snap) => snap.data == true
                ? ListTile(
                    leading: const Icon(Icons.ads_click_rounded),
                    title: const Text('Privacy & ad choices'),
                    subtitle: const Text('Change your advertising preferences'),
                    onTap: ConsentManager.instance.showPrivacyOptions,
                  )
                : const SizedBox.shrink(),
          ),
          ListTile(
            leading: const Icon(Icons.help_outline_rounded),
            title: const Text('How to Play'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _push(context, const HowToPlayScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _push(context, const PrivacyPolicyScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('About'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _push(context, const AboutScreen()),
          ),
        ],
      ),
    );
  }
}
