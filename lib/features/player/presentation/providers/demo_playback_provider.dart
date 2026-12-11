import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the player uses the simulated demo tracks instead of the
/// Spotify app — for the iOS Simulator, which can't run Spotify. Debug
/// builds only: always false in release, whatever was saved. Defaults to
/// on in the simulator and off on real devices; the Profile tab's
/// Developer switch overrides (and remembers) either way.
class DemoPlaybackController extends Notifier<bool> {
  static const _prefsKey = 'paadal_demo_playback_v1';

  /// Whether demo mode can be offered at all (debug builds).
  static const available = kDebugMode;

  /// The iOS Simulator sets this in the app's environment; it can never
  /// run the Spotify app, so demo playback is the sensible default there.
  static bool get isSimulator {
    try {
      return Platform.isIOS &&
          Platform.environment.containsKey('SIMULATOR_DEVICE_NAME');
    } catch (_) {
      return false;
    }
  }

  bool _userSet = false;

  @override
  bool build() {
    if (!available) return false;
    _load();
    return isSimulator;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Never set → keep the default (on for the simulator).
      final saved = prefs.getBool(_prefsKey);
      if (saved != null && !_userSet && saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> set(bool enabled) async {
    if (!available) return;
    _userSet = true;
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, enabled);
    } catch (_) {}
  }
}

final demoPlaybackProvider = NotifierProvider<DemoPlaybackController, bool>(
  DemoPlaybackController.new,
);
