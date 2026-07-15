import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/models/playlist.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';

class PlaylistCard extends StatelessWidget {
  const PlaylistCard({super.key, required this.playlist, this.onTap});

  final Playlist playlist;
  final VoidCallback? onTap;

  static const double _size = 150;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: _size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'cover-${playlist.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: playlist.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: playlist.imageUrl!,
                        width: _size,
                        height: _size,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            ShimmerBox(width: _size, height: _size),
                        errorWidget: (context, url, error) => Container(
                          width: _size,
                          height: _size,
                          color: AppTheme.surfaceVariant,
                          child: const Icon(Icons.queue_music_rounded),
                        ),
                      )
                    : Container(
                        width: _size,
                        height: _size,
                        color: AppTheme.surfaceVariant,
                        child: const Icon(Icons.queue_music_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              playlist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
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
          ShimmerBox(width: PlaylistCard._size, height: PlaylistCard._size),
          SizedBox(height: 8),
          ShimmerBox(width: 110, height: 14),
          SizedBox(height: 4),
          ShimmerBox(width: 60, height: 12),
        ],
      ),
    );
  }
}
