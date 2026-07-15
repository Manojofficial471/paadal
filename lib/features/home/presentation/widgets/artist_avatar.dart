import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/models/artist.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';

class ArtistAvatar extends StatelessWidget {
  const ArtistAvatar({super.key, required this.artist, this.onTap});

  final Artist artist;
  final VoidCallback? onTap;

  static const double _diameter = 104;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: _diameter,
        child: Column(
          children: [
            ClipOval(
              child: artist.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: artist.imageUrl!,
                      width: _diameter,
                      height: _diameter,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const ShimmerBox(
                        width: _diameter,
                        height: _diameter,
                        borderRadius: _diameter / 2,
                      ),
                      errorWidget: (context, url, error) => Container(
                        width: _diameter,
                        height: _diameter,
                        color: AppTheme.surfaceVariant,
                        child: const Icon(Icons.person_rounded),
                      ),
                    )
                  : Container(
                      width: _diameter,
                      height: _diameter,
                      color: AppTheme.surfaceVariant,
                      child: const Icon(Icons.person_rounded),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              artist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class ArtistAvatarSkeleton extends StatelessWidget {
  const ArtistAvatarSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: ArtistAvatar._diameter,
      child: Column(
        children: [
          ShimmerBox(
            width: ArtistAvatar._diameter,
            height: ArtistAvatar._diameter,
            borderRadius: ArtistAvatar._diameter / 2,
          ),
          SizedBox(height: 8),
          ShimmerBox(width: 70, height: 14),
        ],
      ),
    );
  }
}
