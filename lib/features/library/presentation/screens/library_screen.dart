import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/network/connectivity_provider.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../../../player/presentation/utils/play_track_action.dart';
import '../../../player/presentation/utils/track_actions_sheet.dart';
import '../../../search/presentation/widgets/search_result_row.dart';
import '../providers/library_providers.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final threshold = _scrollController.position.maxScrollExtent - 400;
    if (_scrollController.position.pixels >= threshold) {
      ref.read(libraryControllerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(libraryControllerProvider);
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;

    return Scaffold(
      // The hero card replaces the app bar; the list scrolls under the
      // floating nav (bottom inset added as trailing space instead).
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (!isOnline) const OfflineBanner(),
            Expanded(child: _buildBody(state)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(LibraryPageState state) {
    final bottomInset = MediaQuery.paddingOf(context).bottom + 24;

    if (state.isLoadingInitial) {
      return ListView.builder(
        padding: EdgeInsets.only(bottom: bottomInset),
        itemCount: 10,
        itemBuilder: (context, index) => index == 0
            ? const _LikedHero(count: null)
            : const SearchResultRowSkeleton(),
      );
    }

    if (state.error != null) {
      return ErrorState(
        message: friendlyErrorMessage(state.error!),
        onRetry: () => ref.read(libraryControllerProvider.notifier).refresh(),
      );
    }

    if (state.tracks.isEmpty) {
      return const EmptyState(
        icon: Icons.favorite_border_rounded,
        message:
            "Songs you like will show up here.\nTap the heart on any track in Spotify.",
      );
    }

    final tracks = state.tracks;
    return RefreshIndicator(
      onRefresh: () => ref.read(libraryControllerProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.only(bottom: bottomInset),
        // +1 for the hero card at the top.
        itemCount: tracks.length + 1 + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _LikedHero(
              count: tracks.length,
              hasMore: state.hasMore,
              onPlay: () =>
                  playTrackWithFeedback(context, ref, tracks.first.uri),
              onShuffle: () => playTrackWithFeedback(
                context,
                ref,
                tracks[Random().nextInt(tracks.length)].uri,
              ),
            );
          }
          final i = index - 1;
          if (i >= tracks.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          final track = tracks[i];
          return SearchResultRow(
            title: track.name,
            subtitle: track.artistNames,
            imageUrl: track.imageUrl,
            onTap: () => playTrackWithFeedback(context, ref, track.uri),
            onLongPress: () => showTrackActionsSheet(
              context,
              ref,
              uri: track.uri,
              title: track.name,
            ),
            favoriteTrack: track,
          ).animate().fadeIn(delay: (i.clamp(0, 10) * 20).ms, duration: 200.ms);
        },
      ),
    );
  }
}

/// Liked Songs hero: accent gradient card with a big glowing heart, the
/// song count, and Play / Shuffle buttons. [count] null = still loading.
class _LikedHero extends StatelessWidget {
  const _LikedHero({
    required this.count,
    this.hasMore = false,
    this.onPlay,
    this.onShuffle,
  });

  final int? count;
  final bool hasMore;
  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final onAccent = accent.computeLuminance() > .45
        ? Colors.black87
        : Colors.white;
    const radius = BorderRadius.all(Radius.circular(28));
    final countText = count == null
        ? 'Loading…'
        : '$count${hasMore ? '+' : ''} song${count == 1 ? '' : 's'}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(accent, Colors.white, .1)!.withValues(alpha: .55),
              accent.withValues(alpha: .18),
              Colors.black.withValues(alpha: .2),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: .10)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: .25),
              blurRadius: 30,
              spreadRadius: -8,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color.lerp(accent, Colors.white, .3)!, accent],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: .6),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.favorite_rounded,
                      size: 32,
                      color: onAccent,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Liked Songs',
                          style: Theme.of(
                            context,
                          ).textTheme.displayLarge?.copyWith(fontSize: 26),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          countText,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .75),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Pressable(
                      onTap: onPlay,
                      semanticLabel: 'Play liked songs',
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: onPlay == null ? .5 : 1,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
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
                                color: accent.withValues(alpha: .5),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.play_arrow_rounded, color: onAccent),
                              const SizedBox(width: 6),
                              Text(
                                'Play',
                                style: TextStyle(
                                  color: onAccent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Pressable(
                    onTap: onShuffle,
                    semanticLabel: 'Shuffle liked songs',
                    child: GlassSurface(
                      borderRadius: BorderRadius.circular(24),
                      tint: .25,
                      shadow: false,
                      // Sized to its label (a fixed width overflowed with the app font).
                      child: const SizedBox(
                        height: 48,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 18),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shuffle_rounded, size: 20),
                              SizedBox(width: 6),
                              Text(
                                'Shuffle',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: .06, end: 0);
  }
}
