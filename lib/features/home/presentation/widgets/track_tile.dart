import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/models/track.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({super.key, required this.track, this.onTap, this.onLongPress});

  final Track track;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  static const double _size = 140;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        width: _size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: track.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: track.imageUrl!,
                      width: _size,
                      height: _size,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          ShimmerBox(width: _size, height: _size),
                      errorWidget: (context, url, error) => Container(
                        width: _size,
                        height: _size,
                        color: AppTheme.surfaceVariant,
                        child: const Icon(Icons.music_note_rounded),
                      ),
                    )
                  : Container(
                      width: _size,
                      height: _size,
                      color: AppTheme.surfaceVariant,
                      child: const Icon(Icons.music_note_rounded),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              track.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Text(
              track.artistNames,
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

class TrackTileSkeleton extends StatelessWidget {
  const TrackTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: TrackTile._size,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(width: TrackTile._size, height: TrackTile._size),
          SizedBox(height: 8),
          ShimmerBox(width: 100, height: 14),
          SizedBox(height: 4),
          ShimmerBox(width: 70, height: 12),
        ],
      ),
    );
  }
}
