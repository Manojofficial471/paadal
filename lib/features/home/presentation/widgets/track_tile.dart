import 'package:flutter/material.dart';
import '../../../../core/models/track.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/shimmer_box.dart';
import 'cover_image.dart';

/// Song card: rounded cover with a soft shadow and a small glass play
/// button in its corner; squishes when pressed.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    this.onTap,
    this.onLongPress,
  });

  final Track track;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  static const double _size = 144;
  static const double _radius = 18;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Pressable(
      onTap: onTap,
      onLongPress: onLongPress,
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
                  CoverImage(
                    url: track.imageUrl,
                    size: _size,
                    radius: _radius,
                    placeholderIcon: Icons.music_note_rounded,
                  ),
                  // Glass play button (the whole card plays on tap).
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: GlassSurface(
                      borderRadius: BorderRadius.circular(17),
                      tint: .3,
                      shadow: false,
                      child: const SizedBox.square(
                        dimension: 34,
                        child: Icon(Icons.play_arrow_rounded, size: 22),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              track.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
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
          ShimmerBox(
            width: TrackTile._size,
            height: TrackTile._size,
            borderRadius: TrackTile._radius,
          ),
          SizedBox(height: 10),
          ShimmerBox(width: 100, height: 14),
          SizedBox(height: 4),
          ShimmerBox(width: 70, height: 12),
        ],
      ),
    );
  }
}
