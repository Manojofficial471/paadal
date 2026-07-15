import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotify_sdk/models/player_options.dart' show RepeatMode;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/random_lottie_overlay.dart';
import '../../../library/presentation/widgets/like_button.dart';
import '../../domain/player_ui_state.dart';
import '../providers/player_providers.dart';
import '../widgets/equalizer_bars.dart';
import '../widgets/ken_burns_background.dart';
import '../widgets/playback_progress_bar.dart';
import '../widgets/devices_sheet.dart';
import '../widgets/queue_sheet.dart';
import 'lyrics_screen.dart';

class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  // 1 => next (new content enters from the right), -1 => previous (enters
  // from the left). Drives the AnimatedSwitcher's slide direction below,
  // whichever triggered the change — swipe or the skip buttons.
  int _direction = 1;

  void _skipNext() {
    _direction = 1;
    ref.read(playerControllerProvider.notifier).skipNext();
  }

  void _skipPrevious() {
    _direction = -1;
    ref.read(playerControllerProvider.notifier).skipPrevious();
  }

  void _handleSwipeEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -250) {
      _skipNext();
    } else if (velocity > 250) {
      _skipPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(playerControllerProvider);
    final track = playerState.playerState?.track;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          KenBurnsBackground(imageBytes: playerState.artwork),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 32,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const Spacer(),
                      if (playerState.hasTrack)
                        EqualizerBars(isPlaying: !playerState.isPaused),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.devices_rounded),
                        tooltip: 'Devices',
                        onPressed: () => showDevicesSheet(context),
                      ),
                      if (playerState.hasTrack)
                        IconButton(
                          icon: const Icon(Icons.lyrics_outlined),
                          tooltip: 'Lyrics',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LyricsScreen(),
                            ),
                          ),
                        ),
                      if (playerState.hasTrack)
                        IconButton(
                          icon: const Icon(Icons.queue_music_rounded),
                          tooltip: 'Queue',
                          onPressed: () => showQueueSheet(context),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: track == null
                      ? const _NothingPlaying()
                      : GestureDetector(
                          onHorizontalDragEnd: _handleSwipeEnd,
                          behavior: HitTestBehavior.translucent,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 320),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            transitionBuilder: (child, animation) {
                              final offsetAnimation = Tween<Offset>(
                                begin: Offset(_direction.toDouble(), 0),
                                end: Offset.zero,
                              ).animate(animation);
                              return ClipRect(
                                child: SlideTransition(
                                  position: offsetAnimation,
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              key: ValueKey(track.uri),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,

                                children: [
                                  // Placeholder decorative touch — a small
                                  // random dancing character above the cover,
                                  // not covering it.
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 32,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        RandomLottieOverlay(
                                          size: 100,
                                          isPlaying: !playerState.isPaused,
                                          seed: track.uri,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Hero(
                                    tag: 'player-cover',
                                    child: Material(
                                      elevation: 16,
                                      borderRadius: BorderRadius.circular(12),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: playerState.artwork != null
                                            ? Image.memory(
                                                playerState.artwork!,
                                                width: 300,
                                                height: 300,
                                                fit: BoxFit.cover,
                                              )
                                            : Container(
                                                width: 300,
                                                height: 300,
                                                color: AppTheme.surfaceVariant,
                                                child: const Icon(
                                                  Icons.music_note_rounded,
                                                  size: 64,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 32),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          track.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineMedium
                                              ?.copyWith(fontSize: 22),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      // spotify_sdk's Track has no `id` field,
                                      // only `uri` (spotify:track:<id>).
                                      LikeButton(
                                        trackId: track.uri.split(':').last,
                                        size: 24,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    track.artist.name ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 24),
                                  PlaybackProgressBar(
                                    position: playerState.livePosition,
                                    duration: playerState.trackDuration,
                                    onSeekEnd: (position) => ref
                                        .read(playerControllerProvider.notifier)
                                        .seek(position),
                                  ),
                                  const SizedBox(height: 16),
                                  _PlaybackControlsRow(
                                    playerState: playerState,
                                    onSkipNext: _skipNext,
                                    onSkipPrevious: _skipPrevious,
                                  ),
                                  const SizedBox(height: 28),
                                  const _NextUpRow(),
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows what's coming up next via Spotify's `/me/player/queue` Web API
/// endpoint — the App Remote SDK itself has no queue-inspection method, so
/// this is a separate fetch, re-triggered whenever the current track
/// changes. Renders nothing while loading/errored/empty rather than
/// reserving visible space for a rarely-populated section.
class _NextUpRow extends ConsumerWidget {
  const _NextUpRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(queueProvider).valueOrNull ?? const [];
    if (queue.isEmpty) return const SizedBox.shrink();
    final nextTrack = queue.first;

    return Row(
      children: [
        Text(
          'NEXT UP',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: nextTrack.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: nextTrack.imageUrl!,
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 32,
                        height: 32,
                        color: AppTheme.surfaceVariant,
                        child: const Icon(Icons.music_note_rounded, size: 16),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      nextTrack.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      nextTrack.artistNames,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlaybackControlsRow extends ConsumerWidget {
  const _PlaybackControlsRow({
    required this.playerState,
    required this.onSkipNext,
    required this.onSkipPrevious,
  });

  final PlayerUiState playerState;
  final VoidCallback onSkipNext;
  final VoidCallback onSkipPrevious;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = Theme.of(context).colorScheme.primary;
    final options = playerState.playerState?.playbackOptions;
    final isShuffling = options?.isShuffling ?? false;
    final repeatMode = options?.repeatMode ?? RepeatMode.off;
    final controller = ref.read(playerControllerProvider.notifier);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          iconSize: 22,
          icon: Icon(
            Icons.shuffle_rounded,
            color: isShuffling ? accent : Colors.white.withValues(alpha: .6),
          ),
          onPressed: controller.toggleShuffle,
        ),
        IconButton(
          iconSize: 36,
          icon: const Icon(Icons.skip_previous_rounded),
          onPressed: onSkipPrevious,
        ),
        _PlayPauseButton(
          isPaused: playerState.isPaused,
          size: 72,
          onPressed: controller.togglePlayPause,
        ),
        IconButton(
          iconSize: 36,
          icon: const Icon(Icons.skip_next_rounded),
          onPressed: onSkipNext,
        ),
        IconButton(
          iconSize: 22,
          icon: Icon(
            repeatMode == RepeatMode.track
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            color: repeatMode == RepeatMode.off
                ? Colors.white.withValues(alpha: .6)
                : accent,
          ),
          onPressed: controller.cycleRepeatMode,
        ),
      ],
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.isPaused,
    required this.onPressed,
    this.size = 56,
  });

  final bool isPaused;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            color: Colors.black,
            size: size * 0.6,
          ),
        ),
      ),
    );
  }
}

class _NothingPlaying extends StatelessWidget {
  const _NothingPlaying();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.music_off_rounded,
              size: 48,
              color: Colors.white.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              "Nothing's playing right now.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
