import 'package:flutter/material.dart';

/// Dark-mode-first theme. [accent] defaults to Spotify green but is
/// re-derived per-track from album art via palette_generator (see
/// features/player/presentation/providers/accent_color_provider.dart) and
/// threaded down through [accentColorProvider] so the whole app can react
/// to "now playing" mood, not just the player screen.
class AppTheme {
  const AppTheme._();

  static const Color defaultAccent = Color(0xFF1DB954);
  static const Color background = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF181818);
  static const Color surfaceVariant = Color(0xFF282828);

  static ThemeData dark({Color accent = defaultAccent}) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme.copyWith(
        primary: accent,
        surface: surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      textTheme: _textTheme,
      iconTheme: const IconThemeData(color: Colors.white),
      splashColor: accent.withValues(alpha: 0.15),
      highlightColor: Colors.transparent,
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        thumbColor: accent,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
        trackHeight: 3,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.black,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }

  static const _textTheme = TextTheme(
    displayLarge: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5),
    headlineMedium: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
    titleLarge: TextStyle(fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontWeight: FontWeight.w600),
    bodyMedium: TextStyle(fontWeight: FontWeight.w400, color: Colors.white70),
    bodySmall: TextStyle(fontWeight: FontWeight.w400, color: Colors.white60),
    labelLarge: TextStyle(fontWeight: FontWeight.w700),
  );
}
