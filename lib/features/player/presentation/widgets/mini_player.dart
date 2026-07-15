import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/player_providers.dart';
import '../screens/now_playing_screen.dart';
import 'equalizer_bars.dart';

/// Persistent bar docked above the bottom nav — only renders once there's
/// an active track. Tapping it expands into [NowPlayingScreen] with a
/// Hero-driven transition on the album art.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(playerControllerProvider);
    final track = playerState.playerState?.track;

    if (track == null) return const SizedBox.shrink();

    final progress = playerState.trackDuration.inMilliseconds > 0
        ? playerState.livePosition.inMilliseconds /
            playerState.trackDuration.inMilliseconds
        : 0.0;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(_expandRoute()),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariant,
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          ),
        ),
        child: Column(
          children: [
            LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 2,
              backgroundColor: Colors.transparent,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Hero(
                      tag: 'player-cover',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: playerState.artwork != null
                            ? Image.memory(
                                playerState.artwork!,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 44,
                                height: 44,
                                color: AppTheme.surface,
                                child: const Icon(Icons.music_note_rounded,
                                    size: 20),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            track.artist.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    EqualizerBars(
                      isPlaying: !playerState.isPaused,
                      height: 18,
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: Icon(
                        playerState.isPaused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                      ),
                      onPressed: () => ref
                          .read(playerControllerProvider.notifier)
                          .togglePlayPause(),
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

  Route<void> _expandRoute() {
    return PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const NowPlayingScreen(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }
}
