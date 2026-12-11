import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The bottom-navigation designs the user can pick between in Settings.
enum NavStyle {
  dock(
    'Dock',
    'Icons swell under your finger — slide across to switch tabs.',
    Icons.view_week_rounded,
  ),
  orb(
    'Orb',
    'One floating button. Tap it, or long-press and slide to a tab.',
    Icons.radio_button_checked_rounded,
  );

  const NavStyle(this.title, this.description, this.icon);

  final String title;
  final String description;
  final IconData icon;
}

/// Current [NavStyle], persisted on the device. Starts as [NavStyle.dock]
/// and switches to the saved choice as soon as it's read (a frame or two).
/// A saved style that no longer exists falls back to the default.
class NavStyleController extends Notifier<NavStyle> {
  static const _prefsKey = 'paadal_nav_style_v1';

  @override
  NavStyle build() {
    _load();
    return NavStyle.dock;
  }

  /// Set once the user picks a style, so a slow initial load can't
  /// overwrite their choice.
  bool _userPicked = false;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      final match = NavStyle.values.where((s) => s.name == saved);
      if (match.isNotEmpty && !_userPicked) state = match.first;
    } catch (_) {
      // Keep the default if storage is unavailable.
    }
  }

  Future<void> set(NavStyle style) async {
    _userPicked = true;
    state = style;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, style.name);
    } catch (_) {}
  }
}

final navStyleProvider = NotifierProvider<NavStyleController, NavStyle>(
  NavStyleController.new,
);
