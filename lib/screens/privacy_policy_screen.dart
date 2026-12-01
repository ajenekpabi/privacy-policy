import 'package:flutter/material.dart';

import '../app_info.dart';

/// TEMPLATE: review and adapt this text (and host a copy at a public URL,
/// which Google Play requires) before publishing. Not legal advice.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'Overview',
      '${AppInfo.name} (the "App") is an offline puzzle game. This policy explains '
          'what information is handled when you use the App.',
    ),
    (
      'Information stored on your device',
      'The App does not require an account and does not ask for your name, email '
          'address or other personal details. Your progress, settings, coins, '
          'trophies and saved games are stored only on your device. The Daily '
          'Challenge uses your device\'s date to choose the day\'s board.',
    ),
    (
      'Advertising',
      'The App shows ads provided by Google AdMob. AdMob and its partners may '
          'collect and use information such as your device\'s advertising ID, IP '
          'address (which can indicate your approximate location), device and app '
          'information, and how you interact with ads, in order to show ads, '
          'measure their performance and prevent fraud. This may include '
          'personalized ads. See Google\'s Privacy Policy at '
          'policies.google.com/privacy for details.',
    ),
    (
      'Your choices',
      'Where required by law (for example in the European Economic Area and the '
          'United Kingdom), you are asked for your consent before ads are shown, '
          'and you can change your choice at any time in Settings > Privacy & ad '
          'choices. You can also reset your advertising ID or opt out of ad '
          'personalization in your Android settings (Settings > Google > Ads).',
    ),
    (
      'Offline use',
      'All gameplay works without an internet connection. A connection is only '
          'used to load ads.',
    ),
    (
      'Children',
      'The App is not directed to children under 13, and we do not knowingly '
          'collect personal information from children.',
    ),
    (
      'Sharing and security',
      'We do not sell your personal information. Information is shared only with '
          'the advertising provider described above, and is encrypted in transit.',
    ),
    (
      'Changes to this policy',
      'We may update this policy from time to time. The date below shows when it '
          'was last changed.',
    ),
    (
      'Contact us',
      'Questions about this policy? Email ${AppInfo.contactEmail}.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Last updated: ${AppInfo.policyUpdated}', style: t.bodySmall),
          for (final (title, body) in _sections) ...[
            const SizedBox(height: 20),
            Text(
              title,
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(body, style: t.bodyMedium),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
