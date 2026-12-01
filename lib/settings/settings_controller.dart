import 'package:flutter/widgets.dart';

/// App-wide user settings. Kept deliberately tiny: it is exposed through
/// [SettingsScope] and will move into the state-management layer (with saving
/// to disk) in the next step.
class SettingsController extends ChangeNotifier {
  bool _darkMode = true;
  bool _haptics = true;

  bool get darkMode => _darkMode;
  bool get haptics => _haptics;

  void setDarkMode(bool value) {
    if (value == _darkMode) return;
    _darkMode = value;
    notifyListeners();
  }

  void setHaptics(bool value) {
    if (value == _haptics) return;
    _haptics = value;
    notifyListeners();
  }
}

class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    super.key,
    required SettingsController controller,
    required Widget child,
  }) : super(notifier: controller, child: child);

  /// Pass `listen: false` from event handlers (outside build).
  static SettingsController of(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<SettingsScope>()
        : context.getInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope found above this widget.');
    return scope!.notifier!;
  }
}
