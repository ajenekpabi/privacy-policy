import 'package:flutter/material.dart';

import '../app_info.dart';
import '../screens/about_screen.dart';
import '../screens/how_to_play_screen.dart';
import '../screens/level_select_screen.dart';
import '../screens/privacy_policy_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/shop_screen.dart';
import '../screens/trophies_screen.dart';

/// The hamburger menu.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  void _open(BuildContext context, Widget page) {
    final nav = Navigator.of(context);
    nav.pop(); // close the drawer
    nav.push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              color: cs.primaryContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.science_rounded,
                    size: 40,
                    color: cs.onPrimaryContainer,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppInfo.name,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    AppInfo.tagline,
                    style: TextStyle(color: cs.onPrimaryContainer),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_rounded),
              title: const Text('Home'),
              onTap: () => Navigator.of(context).pop(),
            ),
            ListTile(
              leading: const Icon(Icons.grid_view_rounded),
              title: const Text('Levels'),
              onTap: () => _open(context, const LevelSelectScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.storefront_rounded),
              title: const Text('Shop'),
              onTap: () => _open(context, const ShopScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.emoji_events_rounded),
              title: const Text('Trophies'),
              onTap: () => _open(context, const TrophiesScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.help_outline_rounded),
              title: const Text('How to Play'),
              onTap: () => _open(context, const HowToPlayScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.settings_rounded),
              title: const Text('Settings'),
              onTap: () => _open(context, const SettingsScreen()),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy Policy'),
              onTap: () => _open(context, const PrivacyPolicyScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('About'),
              onTap: () => _open(context, const AboutScreen()),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Version ${AppInfo.version}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
