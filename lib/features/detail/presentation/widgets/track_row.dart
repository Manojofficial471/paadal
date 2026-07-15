import 'package:flutter/material.dart';
import '../../../../core/models/track.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../library/presentation/widgets/like_button.dart';

class TrackRow extends StatelessWidget {
  const TrackRow({
    super.key,
    required this.track,
    required this.index,
    this.onTap,
    this.onLongPress,
  });

  final Track track;
  final int index;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: SizedBox(
        width: 28,
        child: Text(
          '${index + 1}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
      title: Text(
        track.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        track.artistNames,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LikeButton(trackId: track.id, size: 20),
          Text(
            formatTrackDuration(track.durationMs),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class TrackRowSkeleton extends StatelessWidget {
  const TrackRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
      leading: SizedBox(width: 28),
      title: Padding(
        padding: EdgeInsets.only(bottom: 6),
        child: ShimmerBox(width: 180, height: 14),
      ),
      subtitle: ShimmerBox(width: 110, height: 12),
    );
  }
}
