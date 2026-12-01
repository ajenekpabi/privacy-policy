import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ads/consent_manager.dart';
import 'app.dart';
import 'log.dart';
import 'state/shared_prefs_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Anything unexpected is logged instead of crashing the app.
  FlutterError.onError = (details) {
    log('[error] ${details.exceptionAsString()}');
    if (kDebugMode) FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    log('[error] $error');
    return true;
  };
  if (!kDebugMode) {
    // A friendly message instead of the grey error box.
    ErrorWidget.builder = (details) => const Material(
      color: Colors.transparent,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Something went wrong. Please restart the app.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  // The bottle layout is designed for portrait.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const ColorSortApp(),
    ),
  );

  // Ads come after the game is on screen and never block it: with no network
  // (or no consent yet) the game just runs without them.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    ConsentManager.instance.start();
  });
}
