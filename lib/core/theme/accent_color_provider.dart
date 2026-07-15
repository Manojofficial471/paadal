import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_theme.dart';

/// App-wide accent color, re-derived from the current track's album art by
/// the player feature (see PaletteGenerator usage in
/// features/player/presentation/providers/now_playing_providers.dart) and
/// consumed here so theming isn't coupled to the player module directly.
final accentColorProvider = StateProvider<Color>((ref) => AppTheme.defaultAccent);
