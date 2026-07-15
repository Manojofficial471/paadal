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

class AlbumDetailScreen extends ConsumerWidget {
  const AlbumDetailScreen({super.key, required this.albumId});

  final String albumId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDetail = ref.watch(albumDetailProvider(albumId));
    final heroTag = 'cover-$albumId';

    return Scaffold(
      body: asyncDetail.when(
        loading: () => CustomScrollView(
          slivers: [
            DetailHeaderSliver(
              heroTag: heroTag,
              imageUrl: null,
              title: '',
              subtitle: '',
              placeholderIcon: Icons.album_rounded,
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
            onRetry: () => ref.invalidate(albumDetailProvider(albumId)),
          ),
        ),
        data: (detail) {
          final album = detail.album;
          final year = (album.releaseDate?.isNotEmpty ?? false)
              ? album.releaseDate!.split('-').first
              : null;
          final subtitle = [
            album.artistNames,
            [
              ?year,
              '${detail.tracks.length} songs',
              if (detail.tracks.isNotEmpty)
                formatTotalDuration(detail.totalDurationMs),
            ].join(' · '),
          ].join('\n');

          return CustomScrollView(
            slivers: [
              DetailHeaderSliver(
                heroTag: heroTag,
                imageUrl: album.imageUrl,
                title: album.name,
                subtitle: subtitle,
              ),
              if (detail.tracks.isEmpty)
                const SliverFillRemaining(
                  child: EmptyState(message: 'No tracks found for this album.'),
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
