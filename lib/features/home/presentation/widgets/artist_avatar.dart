import 'package:flutter/material.dart';
import '../../../../core/models/artist.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/shimmer_box.dart';
import 'cover_image.dart';

/// Round artist photo inside a glowing accent ring; squishes when pressed.
class ArtistAvatar extends StatelessWidget {
  const ArtistAvatar({super.key, required this.artist, this.onTap});

  final Artist artist;
  final VoidCallback? onTap;

  static const double _diameter = 100;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: _diameter + 8,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    accent,
                    accent.withValues(alpha: .15),
                    Color.lerp(accent, Colors.white, .4)!,
                    accent,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: .25),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: CoverImage(
                url: artist.imageUrl,
                size: _diameter,
                radius: _diameter / 2,
                placeholderIcon: Icons.person_rounded,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              artist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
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
      width: ArtistAvatar._diameter + 8,
      child: Column(
        children: [
          ShimmerBox(
            width: ArtistAvatar._diameter + 6,
            height: ArtistAvatar._diameter + 6,
            borderRadius: (ArtistAvatar._diameter + 6) / 2,
          ),
          SizedBox(height: 10),
          ShimmerBox(width: 70, height: 14),
        ],
      ),
    );
  }
}
