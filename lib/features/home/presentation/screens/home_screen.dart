import 'dart:ui';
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
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/pressable.dart';
import '../providers/home_providers.dart';
import '../widgets/cover_image.dart';
import '../widgets/artist_avatar.dart';
import '../widgets/home_section.dart';
import '../widgets/playlist_card.dart';
import '../widgets/track_tile.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final accent = Theme.of(context).colorScheme.primary;

    // Content scrolls *under* the floating glass nav bar (that's what the
    // blur shows), so SafeArea skips the bottom; the bar's height arrives
    // as MediaQuery bottom padding (Scaffold.extendBody) and is added as
    // trailing space instead, so the last row can still scroll clear.
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SliverToBoxAdapter(child: _JumpBackInCard()),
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
                          onTap: () => context.push(AppRoutes.artist(item.id)),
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
                        emptyMessage: "You haven't made any playlists yet.",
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
                    SliverToBoxAdapter(
                      child: SizedBox(height: bottomInset + 24),
                    ),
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

    return Pressable(
          onTap: () => context.go(AppRoutes.profile),
          semanticLabel: 'Profile',
          child: Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [accent, Color.lerp(accent, Colors.white, .5)!, accent],
              ),
              boxShadow: [
                BoxShadow(color: accent.withValues(alpha: .45), blurRadius: 14),
              ],
            ),
            child: CircleAvatar(
              radius: 21,
              backgroundColor: AppTheme.surfaceVariant,
              backgroundImage: profile?.imageUrl != null
                  ? CachedNetworkImageProvider(profile!.imageUrl!)
                  : null,
              child: profile?.imageUrl == null
                  ? const Icon(Icons.person_rounded, size: 20)
                  : null,
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 300.ms)
        .scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1, 1),
          curve: Curves.easeOutBack,
        );
  }
}

/// "Jump back in": a big glass card for the most recently played song —
/// blurred artwork behind, cover on the left, a glowing play orb on the
/// right. Tap anywhere to play it and open the player. Hidden until the
/// history has loaded (or if it's empty).
class _JumpBackInCard extends ConsumerWidget {
  const _JumpBackInCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(recentlyPlayedProvider).valueOrNull?.firstOrNull;
    if (track == null) return const SizedBox.shrink();
    final accent = Theme.of(context).colorScheme.primary;
    const radius = BorderRadius.all(Radius.circular(26));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Pressable(
        pressedScale: .97,
        semanticLabel: 'Jump back in: ${track.name}',
        onTap: () => playTrackAndOpenNowPlaying(context, ref, track.uri),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: .28),
                blurRadius: 30,
                spreadRadius: -8,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: SizedBox(
              height: 118,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Blurred, darkened artwork as the card's background.
                  if (track.imageUrl != null)
                    ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                      child: CachedNetworkImage(
                        imageUrl: track.imageUrl!,
                        fit: BoxFit.cover,
                        color: Colors.black.withValues(alpha: .35),
                        colorBlendMode: BlendMode.darken,
                      ),
                    ),
                  GlassSurface(
                    borderRadius: radius,
                    tint: .15,
                    shadow: false,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CoverImage(
                            url: track.imageUrl,
                            size: 90,
                            radius: 16,
                            placeholderIcon: Icons.music_note_rounded,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'JUMP BACK IN',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4,
                                    color: Color.lerp(accent, Colors.white, .3),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  track.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  track.artistNames,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Glowing play orb (the whole card plays on tap).
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color.lerp(accent, Colors.white, .2)!,
                                  accent,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: .55),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.play_arrow_rounded,
                              size: 30,
                              color: accent.computeLuminance() > .45
                                  ? Colors.black87
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: .08, end: 0);
  }
}
