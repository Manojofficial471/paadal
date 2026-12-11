import 'package:flutter/material.dart';
import '../../../../core/models/playlist.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/shimmer_box.dart';
import 'cover_image.dart';

/// Playlist card: rounded cover with a soft shadow and a glass track-count
/// chip; squishes when pressed. Hero-linked to the playlist header.
class PlaylistCard extends StatelessWidget {
  const PlaylistCard({super.key, required this.playlist, this.onTap});

  final Playlist playlist;
  final VoidCallback? onTap;

  static const double _size = 150;
  static const double _radius = 18;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: _size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius),
                boxShadow: coverShadow(accent),
              ),
              child: Stack(
                children: [
                  Hero(
                    tag: 'cover-${playlist.id}',
                    child: CoverImage(
                      url: playlist.imageUrl,
                      size: _size,
                      radius: _radius,
                      placeholderIcon: Icons.queue_music_rounded,
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: GlassSurface(
                      borderRadius: BorderRadius.circular(10),
                      tint: .35,
                      shadow: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.music_note_rounded, size: 12),
                            const SizedBox(width: 3),
                            Text(
                              '${playlist.trackCount}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              playlist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${playlist.trackCount} tracks',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class PlaylistCardSkeleton extends StatelessWidget {
  const PlaylistCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: PlaylistCard._size,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(
            width: PlaylistCard._size,
            height: PlaylistCard._size,
            borderRadius: PlaylistCard._radius,
          ),
          SizedBox(height: 10),
          ShimmerBox(width: 110, height: 14),
          SizedBox(height: 4),
          ShimmerBox(width: 60, height: 12),
        ],
      ),
    );
  }
}
