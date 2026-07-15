import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/artist.dart';
import '../../../../core/models/playlist.dart';
import '../../../../core/models/track.dart';
import '../../../../core/network/connectivity_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../../../player/presentation/utils/play_track_action.dart';
import '../../../player/presentation/utils/track_actions_sheet.dart';
import '../providers/home_providers.dart';
import '../widgets/artist_avatar.dart';
import '../widgets/home_section.dart';
import '../widgets/playlist_card.dart';
import '../widgets/profile_sheet.dart';
import '../widgets/track_tile.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (!isOnline) const OfflineBanner(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(recentlyPlayedProvider);
                  ref.invalidate(topArtistsProvider);
                  ref.invalidate(topTracksProvider);
                  ref.invalidate(yourPlaylistsProvider);
                },
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              accent.withValues(alpha: .16),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      greetingForNow(),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white70,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Consumer(
                                      builder: (context, ref, _) {
                                        final name = ref
                                            .watch(userProfileProvider)
                                            .valueOrNull
                                            ?.displayName;
                                        return Text(
                                          name ?? 'Paadal',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .displayLarge
                                              ?.copyWith(fontSize: 26),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ).animate().fadeIn(duration: 300.ms),
                              const SizedBox(width: 12),
                              _ProfileAvatarButton(accent: accent),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: HomeSection<Track>(
                        title: 'Recently played',
                        provider: recentlyPlayedProvider,
                        emptyMessage:
                            "Nothing played yet — start something on\nSpotify and it'll show up here.",
                        skeletonBuilder: (context) => const TrackTileSkeleton(),
                        itemBuilder: (context, item, index) => TrackTile(
                          track: item,
                          onTap: () =>
                              playTrackWithFeedback(context, ref, item.uri),
                          onLongPress: () => showTrackActionsSheet(
                            context,
                            ref,
                            uri: item.uri,
                            title: item.name,
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: HomeSection<Artist>(
                        title: 'Your top artists',
                        provider: topArtistsProvider,
                        emptyMessage:
                            'Keep listening and your top artists\nwill show up here.',
                        skeletonBuilder: (context) =>
                            const ArtistAvatarSkeleton(),
                        itemBuilder: (context, item, index) => ArtistAvatar(
                          artist: item,
                          onTap: () =>
                              context.push(AppRoutes.artist(item.id)),
                        ),
                        baseAnimationDelayMs: 80,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: HomeSection<Track>(
                        title: 'Your top tracks',
                        provider: topTracksProvider,
                        emptyMessage:
                            'Keep listening and your most-played\ntracks will show up here.',
                        skeletonBuilder: (context) => const TrackTileSkeleton(),
                        itemBuilder: (context, item, index) => TrackTile(
                          track: item,
                          onTap: () =>
                              playTrackWithFeedback(context, ref, item.uri),
                          onLongPress: () => showTrackActionsSheet(
                            context,
                            ref,
                            uri: item.uri,
                            title: item.name,
                          ),
                        ),
                        baseAnimationDelayMs: 120,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: HomeSection<Playlist>(
                        title: 'Your playlists',
                        provider: yourPlaylistsProvider,
                        emptyMessage:
                            "You haven't made any playlists yet.",
                        skeletonBuilder: (context) =>
                            const PlaylistCardSkeleton(),
                        itemBuilder: (context, item, index) => PlaylistCard(
                          playlist: item,
                          onTap: () =>
                              context.push(AppRoutes.playlist(item.id)),
                        ),
                        baseAnimationDelayMs: 200,
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatarButton extends ConsumerWidget {
  const _ProfileAvatarButton({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;

    return GestureDetector(
      onTap: () => showProfileSheet(context),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: accent.withValues(alpha: .6), width: 1.5),
        ),
        child: CircleAvatar(
          radius: 20,
          backgroundColor: AppTheme.surfaceVariant,
          backgroundImage: profile?.imageUrl != null
              ? CachedNetworkImageProvider(profile!.imageUrl!)
              : null,
          child: profile?.imageUrl == null
              ? const Icon(Icons.person_rounded, size: 20)
              : null,
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1, 1),
          curve: Curves.easeOutBack,
        );
  }
}
