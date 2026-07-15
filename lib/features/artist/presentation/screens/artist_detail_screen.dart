import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../../../detail/presentation/widgets/track_row.dart';
import '../../../player/presentation/utils/play_track_action.dart';
import '../../../player/presentation/utils/track_actions_sheet.dart';
import '../providers/artist_providers.dart';
import '../widgets/album_card.dart';

class ArtistDetailScreen extends ConsumerWidget {
  const ArtistDetailScreen({super.key, required this.artistId});

  final String artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDetail = ref.watch(artistDetailProvider(artistId));

    return Scaffold(
      body: asyncDetail.when(
        loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        error: (error, stackTrace) => Center(
          child: ErrorState(
            message: friendlyErrorMessage(error),
            onRetry: () => ref.invalidate(artistDetailProvider(artistId)),
          ),
        ),
        data: (detail) {
          final artist = detail.artist;
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 280,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding:
                      const EdgeInsets.only(left: 56, right: 16, bottom: 16),
                  title: Text(
                    artist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  background: artist.imageUrl != null
                      ? Image.network(artist.imageUrl!, fit: BoxFit.cover)
                      : Container(color: Theme.of(context).colorScheme.surface),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        artist.name,
                        style: Theme.of(context)
                            .textTheme
                            .displayLarge
                            ?.copyWith(fontSize: 26),
                      ),
                      const SizedBox(height: 6),
                      if (artist.followers != null)
                        Text(
                          '${_formatFollowers(artist.followers!)} followers',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      if (artist.genres.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            artist.genres.take(3).join(' · '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (detail.topTracks.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(
                      'Popular',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                SliverList.builder(
                  itemCount:
                      detail.topTracks.length > 5 ? 5 : detail.topTracks.length,
                  itemBuilder: (context, index) {
                    final track = detail.topTracks[index];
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
                    ).animate().fadeIn(
                          delay: (index * 30).ms,
                          duration: 220.ms,
                        );
                  },
                ),
              ],
              if (detail.albums.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 20, 16, 4),
                    child: Text(
                      'Discography',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 210,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: detail.albums.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final album = detail.albums[index];
                        return AlbumCard(
                          album: album,
                          onTap: () =>
                              context.push(AppRoutes.album(album.id)),
                        ).animate().fadeIn(
                              delay: (index * 40).ms,
                              duration: 250.ms,
                            );
                      },
                    ),
                  ),
                ),
              ],
              if (detail.topTracks.isEmpty && detail.albums.isEmpty)
                const SliverFillRemaining(
                  child: EmptyState(
                    message: 'No tracks or albums found for this artist.',
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          );
        },
      ),
    );
  }

  String _formatFollowers(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}
