import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/models/album.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';

class AlbumCard extends StatelessWidget {
  const AlbumCard({super.key, required this.album, this.onTap});

  final Album album;
  final VoidCallback? onTap;

  static const double _size = 140;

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
              tag: 'cover-${album.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: album.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: album.imageUrl!,
                        width: _size,
                        height: _size,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            ShimmerBox(width: _size, height: _size),
                        errorWidget: (context, url, error) => Container(
                          width: _size,
                          height: _size,
                          color: AppTheme.surfaceVariant,
                          child: const Icon(Icons.album_rounded),
                        ),
                      )
                    : Container(
                        width: _size,
                        height: _size,
                        color: AppTheme.surfaceVariant,
                        child: const Icon(Icons.album_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              album.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Text(
              (album.releaseDate?.isNotEmpty ?? false)
                  ? album.releaseDate!.split('-').first
                  : '',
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

class AlbumCardSkeleton extends StatelessWidget {
  const AlbumCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: AlbumCard._size,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(width: AlbumCard._size, height: AlbumCard._size),
          SizedBox(height: 8),
          ShimmerBox(width: 100, height: 14),
          SizedBox(height: 4),
          ShimmerBox(width: 50, height: 12),
        ],
      ),
    );
  }
}
