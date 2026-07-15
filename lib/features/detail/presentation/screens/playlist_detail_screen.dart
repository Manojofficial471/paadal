import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../../../player/presentation/utils/play_track_action.dart';
import '../../../player/presentation/utils/track_actions_sheet.dart';
import '../providers/detail_providers.dart';
import '../widgets/detail_header_sliver.dart';
import '../widgets/track_row.dart';

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDetail = ref.watch(playlistDetailProvider(playlistId));
    final heroTag = 'cover-$playlistId';

    return Scaffold(
      body: asyncDetail.when(
        loading: () => CustomScrollView(
          slivers: [
            DetailHeaderSliver(
              heroTag: heroTag,
              imageUrl: null,
              title: '',
              subtitle: '',
              placeholderIcon: Icons.queue_music_rounded,
            ),
            SliverList.builder(
              itemCount: 8,
              itemBuilder: (context, index) => const TrackRowSkeleton(),
            ),
          ],
        ),
        error: (error, stackTrace) => Center(
          child: ErrorState(
            message: friendlyErrorMessage(error),
            onRetry: () => ref.invalidate(playlistDetailProvider(playlistId)),
          ),
        ),
        data: (detail) {
          final playlist = detail.playlist;
          final subtitle = [
            if (playlist.description?.isNotEmpty ?? false) playlist.description!,
            'By ${playlist.ownerName} · ${detail.tracks.length} songs'
                '${detail.tracks.isEmpty ? '' : ', ${formatTotalDuration(detail.totalDurationMs)}'}',
          ].join('\n');

          return CustomScrollView(
            slivers: [
              DetailHeaderSliver(
                heroTag: heroTag,
                imageUrl: playlist.imageUrl,
                title: playlist.name,
                subtitle: subtitle,
                placeholderIcon: Icons.queue_music_rounded,
              ),
              if (detail.tracks.isEmpty)
                const SliverFillRemaining(
                  child: EmptyState(message: 'This playlist has no tracks yet.'),
                )
              else
                SliverList.builder(
                  itemCount: detail.tracks.length,
                  itemBuilder: (context, index) {
                    final track = detail.tracks[index];
                    return TrackRow(
                      track: track,
                      index: index,
                      onTap: () =>
                          playTrackWithFeedback(context, ref, track.uri),
                      onLongPress: () => showTrackActionsSheet(
                        context,
                        ref,
                        uri: track.uri,
                        title: track.name,
                      ),
                    )
                        .animate()
                        .fadeIn(
                          delay: (index.clamp(0, 10) * 25).ms,
                          duration: 220.ms,
                        );
                  },
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        },
      ),
    );
  }
}
