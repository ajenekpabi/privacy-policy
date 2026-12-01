import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import 'daily_state.dart';
import 'shared_prefs_provider.dart';

/// Daily Challenge streak and history, saved on every change.
class DailyNotifier extends Notifier<DailyState> {
  static const _key = 'daily_v1';

  @override
  DailyState build() {
    final raw = ref.read(sharedPrefsProvider).getString(_key);
    if (raw != null) {
      try {
        return DailyState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        log('[daily] saved streak was unreadable, starting fresh');
      }
    }
    return const DailyState();
  }

  void complete(int day) {
    state = state.completed(day);
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(state.toJson()));
  }

  void reset() {
    state = const DailyState();
    ref.read(sharedPrefsProvider).remove(_key);
  }
}

final dailyProvider = NotifierProvider<DailyNotifier, DailyState>(
  DailyNotifier.new,
);
