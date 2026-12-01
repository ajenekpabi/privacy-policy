import 'package:flutter/material.dart';

import '../app_info.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: cs.primaryContainer,
                child: Icon(
                  Icons.science_rounded,
                  size: 48,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppInfo.name,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text('Version ${AppInfo.version}'),
              const SizedBox(height: 16),
              Text(
                AppInfo.tagline,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text('Made by ${AppInfo.developer}'),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.description_outlined),
                label: const Text('Open-source licenses'),
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: AppInfo.name,
                  applicationVersion: AppInfo.version,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
