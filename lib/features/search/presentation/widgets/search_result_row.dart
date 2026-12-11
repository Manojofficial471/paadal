import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/models/track.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../library/presentation/widgets/like_button.dart';

/// One search-result row shared by tracks/albums/artists/playlists — only
/// the image shape (circle for artists) and text differ per type. Styled
/// as a soft rounded card (rather than a plain ListTile) with an
/// accent-tinted press ripple for a more premium feel.
class SearchResultRow extends StatelessWidget {
  const SearchResultRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    this.isCircleImage = false,
    this.placeholderIcon = Icons.music_note_rounded,
    this.onTap,
    this.onLongPress,
    this.heroTag,
    this.favoriteTrack,
  });

  final String title;
  final String subtitle;
  final String? imageUrl;
  final bool isCircleImage;
  final IconData placeholderIcon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? heroTag;

  /// When set, shows a [LikeButton] instead of the chevron — only tracks
  /// can be favorited, so albums/artists/playlists leave this null and
  /// keep the plain chevron.
  final Track? favoriteTrack;

  static const double _size = 54;

  @override
  Widget build(BuildContext context) {
    final borderRadius = isCircleImage
        ? BorderRadius.circular(_size)
        : BorderRadius.circular(12);

    final image = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: imageUrl != null
            ? CachedNetworkImage(
                imageUrl: imageUrl!,
                width: _size,
                height: _size,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    ShimmerBox(width: _size, height: _size),
                errorWidget: (context, url, error) => Container(
                  width: _size,
                  height: _size,
                  color: AppTheme.surfaceVariant,
                  child: Icon(placeholderIcon, size: 20),
                ),
              )
            : Container(
                width: _size,
                height: _size,
                color: AppTheme.surfaceVariant,
                child: Icon(placeholderIcon, size: 20),
              ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Pressable(
        pressedScale: .97,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              children: [
                heroTag != null ? Hero(tag: heroTag!, child: image) : image,
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (favoriteTrack != null)
                  LikeButton(track: favoriteTrack!, size: 20)
                else if (onTap != null)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: Colors.white.withValues(alpha: .25),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SearchResultRowSkeleton extends StatelessWidget {
  const SearchResultRowSkeleton({super.key, this.isCircleImage = false});

  final bool isCircleImage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          ShimmerBox(
            width: SearchResultRow._size,
            height: SearchResultRow._size,
            borderRadius: isCircleImage ? SearchResultRow._size : 12,
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              ShimmerBox(width: 160, height: 14),
              SizedBox(height: 6),
              ShimmerBox(width: 100, height: 12),
            ],
          ),
        ],
      ),
    );
  }
}
