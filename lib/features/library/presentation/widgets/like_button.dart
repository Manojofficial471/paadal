import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/track.dart';
import '../providers/local_favorites_providers.dart';

/// Heart icon toggling whether a track is in Paadal's local Favorites.
/// Spotify blocks the real Save/Remove Tracks endpoints for apps in
/// Development Mode, so this is intentionally a device-local list, not a
/// sync to the user's actual Spotify Liked Songs — writes are instant
/// (SharedPreferences) with no network round trip or failure mode to
/// handle.
class LikeButton extends ConsumerWidget {
  const LikeButton({super.key, required this.track, this.size = 22});

  final Track track;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      localFavoritesProvider.select((favs) => favs.containsKey(track.id)),
    );
    final accent = Theme.of(context).colorScheme.primary;

    return IconButton(
      iconSize: size,
      visualDensity: VisualDensity.compact,
      icon: Icon(
        isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        color: isFavorite ? accent : Colors.white.withValues(alpha: .7),
      ),
      onPressed: () =>
          ref.read(localFavoritesProvider.notifier).toggle(track),
    );
  }
}
