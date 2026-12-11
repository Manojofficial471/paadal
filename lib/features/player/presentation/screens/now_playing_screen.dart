import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotify_sdk/models/player_options.dart' show RepeatMode;
import 'package:spotify_sdk/models/track.dart' as sdk;
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../core/models/track.dart' as core;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../library/presentation/providers/local_favorites_providers.dart';
import '../../../library/presentation/widgets/like_button.dart';
import '../../domain/player_ui_state.dart';
import '../providers/player_providers.dart';
import '../widgets/equalizer_bars.dart';
import '../widgets/ken_burns_background.dart';
import '../widgets/lyrics_panel.dart';
import '../widgets/playback_progress_bar.dart';
import '../widgets/devices_sheet.dart';
import '../widgets/queue_sheet.dart';
import 'lyrics_screen.dart';

class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  /// Shared slide-up transition used everywhere the player expands into
  /// this screen (mini player, search results, ...) so it looks the same
  /// no matter where the tap originated.
  static Route<void> route() {
    return PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const NowPlayingScreen(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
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

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  // 1 => next (new content enters from the right), -1 => previous (enters
  // from the left). Drives the AnimatedSwitcher's slide direction below,
  // whichever triggered the change — swipe or the skip buttons.
  int _direction = 1;

  // Tracks whether the wakelock is currently held, so rotating back and
  // forth doesn't spam enable/disable calls.
  bool _wakelockHeld = false;

  /// Swipe-down-to-dismiss: how far the player has been pulled down.
  double _pull = 0;
  bool _pulling = false;
  static const _dismissDistance = 140.0;

  void _onPullUpdate(DragUpdateDetails d) {
    // Only downward pulls start it; once started, follow both ways.
    if (_pull == 0 && d.delta.dy < 0) return;
    setState(() {
      _pulling = true;
      _pull = (_pull + d.delta.dy).clamp(0.0, double.infinity);
    });
  }

  void _onPullEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (_pull > _dismissDistance || (v > 900 && _pull > 20)) {
      HapticFeedback.lightImpact();
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _pulling = false;
      _pull = 0; // springs back (see AnimatedSlide/Scale in build)
    });
  }

  // Landscape "song mode" is a hands-off desk/stand display (lyrics,
  // ambient glow, a clock) — that's the only orientation where keeping the
  // screen from sleeping actually makes sense. Portrait is a normal screen
  // people expect to time out as usual.
  void _syncWakelock(bool isLandscape) {
    if (isLandscape == _wakelockHeld) return;
    _wakelockHeld = isLandscape;
    if (isLandscape) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }

  @override
  void dispose() {
    if (_wakelockHeld) WakelockPlus.disable();
    super.dispose();
  }

  void _skipNext() {
    _direction = 1;
    ref.read(playerControllerProvider.notifier).skipNext();
  }

  void _skipPrevious() {
    _direction = -1;
    ref.read(playerControllerProvider.notifier).skipPrevious();
  }

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(playerControllerProvider);
    final track = playerState.playerState?.track;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _syncWakelock(isLandscape),
    );

    final canPull = track != null && !isLandscape;
    final pullT = (_pull / 600).clamp(0.0, 1.0);
    final springBack = Duration(milliseconds: _pulling ? 0 : 380);

    final page = Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          KenBurnsBackground(imageBytes: playerState.artwork),
          const _AmbientOrbs(),
          SafeArea(
            child: track == null
                ? Column(
                    children: [
                      const _TopBar(hasTrack: false),
                      const Expanded(child: _NothingPlaying()),
                    ],
                  )
                : isLandscape
                ? _LandscapeSongMode(
                    playerState: playerState,
                    onSkipNext: _skipNext,
                    onSkipPrevious: _skipPrevious,
                  )
                : Column(
                    children: [
                      const _TopBar(hasTrack: true),
                      Expanded(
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
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            // Sized from the space actually available
                            // (after the notch / home bar), so nothing
                            // overflows on any phone: the art takes what's
                            // left after the fixed parts, and "Next up"
                            // drops out on short screens.
                            child: LayoutBuilder(
                              builder: (context, box) {
                                // Fixed parts: title (2 lines), artist,
                                // scrubber, control pill and gaps, plus the
                                // orb hanging below the art. "Next up" only
                                // if the cover still gets a decent size.
                                const reserved = 252.0;
                                const nextUpHeight = 84.0;
                                double artFor(double h) {
                                  // Box = art + ~58px of hanging orb.
                                  final art = h - reserved - 58;
                                  return art.clamp(
                                    _CurvedCover.minSize,
                                    box.maxWidth,
                                  );
                                }

                                final showNextUp =
                                    box.maxHeight -
                                        reserved -
                                        nextUpHeight -
                                        58 >=
                                    250;
                                final artSize = artFor(
                                  showNextUp
                                      ? box.maxHeight - nextUpHeight
                                      : box.maxHeight,
                                );
                                final coreTrack = core.Track(
                                  id: track.uri.split(':').last,
                                  name: track.name,
                                  artistNames: track.artist.name ?? '',
                                  albumName: track.album.name ?? '',
                                  durationMs: track.duration,
                                  uri: track.uri,
                                );
                                return Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _ArtMotion(
                                      playing: !playerState.isPaused,
                                      child: _CurvedCover(
                                        size: artSize,
                                        artwork: playerState.artwork,
                                        track: coreTrack,
                                        playing: !playerState.isPaused,
                                        onSkipNext: _skipNext,
                                        onSkipPrevious: _skipPrevious,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      track.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -.3,
                                            height: 1.15,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      track.artist.name ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            fontSize: 15,
                                            color: Colors.white.withValues(
                                              alpha: .7,
                                            ),
                                          ),
                                    ),
                                    const SizedBox(height: 14),
                                    PlaybackProgressBar(
                                      position: playerState.livePosition,
                                      duration: playerState.trackDuration,
                                      onSeekEnd: (position) => ref
                                          .read(
                                            playerControllerProvider.notifier,
                                          )
                                          .seek(position),
                                    ),
                                    const SizedBox(height: 12),
                                    _SecondaryControlsRow(
                                      playerState: playerState,
                                      track: coreTrack,
                                    ),
                                    if (showNextUp) ...[
                                      const SizedBox(height: 20),
                                      const _NextUpRow(),
                                    ],
                                  ],
                                );
                              },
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

    if (!canPull) return page;

    // Swipe down anywhere: the page follows the finger as a rounded card
    // over a dimming backdrop, and closes past [_dismissDistance] (or on a
    // quick flick); otherwise it springs back.
    return GestureDetector(
      onVerticalDragUpdate: _onPullUpdate,
      onVerticalDragEnd: _onPullEnd,
      onVerticalDragCancel: () => setState(() {
        _pulling = false;
        _pull = 0;
      }),
      child: ColoredBox(
        color: Colors.black.withValues(alpha: .5 * (1 - pullT)),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _pull),
          duration: springBack,
          curve: Curves.easeOutBack,
          builder: (context, pull, child) {
            final t = (pull / 600).clamp(0.0, 1.0);
            return Transform.translate(
              offset: Offset(0, pull),
              child: Transform.scale(
                scale: 1 - .08 * t,
                alignment: Alignment.topCenter,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular((pull / 3).clamp(0, 36)),
                  child: child,
                ),
              ),
            );
          },
          child: page,
        ),
      ),
    );
  }
}

/// Album art that "breathes" with playback — eases back when paused and
/// springs forward on play — and tilts in 3D toward the finger while
/// touched. Uses a [Listener] (not a gesture recognizer) to follow the
/// pointer, so it never competes with the card's own buttons and swipes.
class _ArtMotion extends StatefulWidget {
  const _ArtMotion({required this.playing, required this.child});

  final bool playing;
  final Widget child;

  @override
  State<_ArtMotion> createState() => _ArtMotionState();
}

class _ArtMotionState extends State<_ArtMotion> {
  static const _maxTilt = .14; // radians (~8°)

  /// Pointer offset from centre, -1..1 on each axis; zero when not touched.
  Offset _tilt = Offset.zero;

  void _track(PointerEvent e, Size size) {
    if (size.isEmpty) return;
    final dx = (e.localPosition.dx / size.width) * 2 - 1;
    final dy = (e.localPosition.dy / size.height) * 2 - 1;
    setState(() => _tilt = Offset(dx.clamp(-1.0, 1.0), dy.clamp(-1.0, 1.0)));
  }

  void _reset() => setState(() => _tilt = Offset.zero);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Listener(
          onPointerDown: (e) => _track(e, size),
          onPointerMove: (e) => _track(e, size),
          onPointerUp: (_) => _reset(),
          onPointerCancel: (_) => _reset(),
          child: AnimatedScale(
            scale: widget.playing ? 1 : .9,
            duration: const Duration(milliseconds: 520),
            curve: widget.playing ? Curves.easeOutBack : Curves.easeOutCubic,
            child: TweenAnimationBuilder<Offset>(
              tween: Tween(end: _tilt),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              builder: (context, tilt, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, .0012) // perspective
                  ..rotateX(-tilt.dy * _maxTilt)
                  ..rotateY(tilt.dx * _maxTilt),
                child: child,
              ),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}

/// Portrait top bar — just the back button and a single queue-glyph icon
/// (Devices and Lyrics moved down into [_SecondaryControlsRow], nested next
/// to shuffle/repeat), rather than a row of separate icon buttons or a
/// bottom-sheet chooser. Landscape uses its own compact bar built into
/// [_LandscapeSongMode].
class _TopBar extends StatelessWidget {
  const _TopBar({required this.hasTrack});

  final bool hasTrack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const Spacer(),
          if (hasTrack)
            IconButton(
              icon: const Icon(Icons.queue_music_rounded),
              tooltip: 'Queue',
              onPressed: () => showQueueSheet(context),
            ),
        ],
      ),
    );
  }
}

/// Landscape "song mode" — a premium listening dashboard: cover art and
/// controls anchored on the left, lyrics scrolling in step with playback
/// on the right, and a live clock up top so it doubles as a bedside/desk
/// display while the phone sits sideways.
///
/// Chrome (top bar, transport controls, progress bar) dims to a low-opacity
/// "ambient" state after a few seconds of no touch input — like a
/// screensaver — while the art, title, and lyrics stay fully visible. Any
/// touch (including the next/previous swipe) brings it back immediately.
class _LandscapeSongMode extends ConsumerStatefulWidget {
  const _LandscapeSongMode({
    required this.playerState,
    required this.onSkipNext,
    required this.onSkipPrevious,
  });

  final PlayerUiState playerState;
  final VoidCallback onSkipNext;
  final VoidCallback onSkipPrevious;

  static const _lyricsColumnWidth = 420.0;

  @override
  ConsumerState<_LandscapeSongMode> createState() => _LandscapeSongModeState();
}

class _LandscapeSongModeState extends ConsumerState<_LandscapeSongMode> {
  static const _idleDelay = Duration(seconds: 7);
  static const _dimOpacity = 0.28;

  Timer? _idleTimer;
  bool _dimmed = false;

  @override
  void initState() {
    super.initState();
    _resetIdleTimer();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    if (_dimmed) setState(() => _dimmed = false);
    _idleTimer = Timer(_idleDelay, () {
      if (mounted) setState(() => _dimmed = true);
    });
  }

  void _handleSwipeEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -250) {
      widget.onSkipNext();
    } else if (velocity > 250) {
      widget.onSkipPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playerState = widget.playerState;
    final track = playerState.playerState!.track!;

    return Listener(
      onPointerDown: (_) => _resetIdleTimer(),
      child: GestureDetector(
        onHorizontalDragEnd: _handleSwipeEnd,
        behavior: HitTestBehavior.translucent,
        child: Column(
          children: [
            AnimatedOpacity(
              opacity: _dimmed ? _dimOpacity : 1.0,
              duration: const Duration(milliseconds: 700),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 30,
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    EqualizerBars(isPlaying: !playerState.isPaused),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.devices_rounded, size: 20),
                      tooltip: 'Devices',
                      onPressed: () => showDevicesSheet(context),
                    ),
                    IconButton(
                      icon: const Icon(Icons.queue_music_rounded, size: 20),
                      tooltip: 'Queue',
                      onPressed: () => showQueueSheet(context),
                    ),
                    const Spacer(),
                    const _LiveClock(),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 4, 28, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 300,
                      child: _LandscapeBanner(
                        track: track,
                        playerState: playerState,
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ClipRect(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth:
                                        _LandscapeSongMode._lyricsColumnWidth,
                                  ),
                                  child: LyricsPanel(
                                    padding: const EdgeInsets.only(right: 4),
                                    topPadding: 44,
                                    bottomPadding: 12,
                                    activeFontSize: 22,
                                    inactiveFontSize: 16,
                                    showSyncButton: true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedOpacity(
                            opacity: _dimmed ? _dimOpacity : 1.0,
                            duration: const Duration(milliseconds: 700),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: _LandscapeSongMode._lyricsColumnWidth,
                              ),
                              child: Consumer(
                                builder: (context, ref, _) =>
                                    PlaybackProgressBar(
                                      position: playerState.livePosition,
                                      duration: playerState.trackDuration,
                                      onSeekEnd: (position) => ref
                                          .read(
                                            playerControllerProvider.notifier,
                                          )
                                          .seek(position),
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _LandscapeBanner extends StatelessWidget {
  const _LandscapeBanner({required this.track, required this.playerState});

  final sdk.Track track;
  final PlayerUiState playerState;

  @override
  Widget build(BuildContext context) {
    final isPlaying = !playerState.isPaused;

    Widget art = Hero(
      tag: 'player-cover',
      child: Material(
        elevation: 20,
        borderRadius: BorderRadius.circular(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: playerState.artwork != null
              ? Image.memory(
                  playerState.artwork!,
                  width: 176,
                  height: 176,
                  fit: BoxFit.cover,
                )
              : Container(
                  width: 176,
                  height: 176,
                  color: AppTheme.surfaceVariant,
                  child: const Icon(Icons.music_note_rounded, size: 56),
                ),
        ),
      ),
    );

    if (isPlaying) {
      art = art
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(end: 1.035, duration: 1800.ms, curve: Curves.easeInOut);
    }

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          art,
          const SizedBox(height: 20),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  track.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              LikeButton(
                track: core.Track(
                  id: track.uri.split(':').last,
                  name: track.name,
                  artistNames: track.artist.name ?? '',
                  albumName: track.album.name ?? '',
                  durationMs: track.duration,
                  uri: track.uri,
                ),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            track.artist.name ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// A wall-clock in the corner of song mode, ticking every second — dressed
/// up as a small glass pill (like a widget) rather than plain text, since
/// this doubles as a bedside/desk display while the phone sits sideways.
class _LiveClock extends StatefulWidget {
  const _LiveClock();

  @override
  State<_LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<_LiveClock> {
  late Timer _timer;
  late DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final is24Hour = MediaQuery.of(context).alwaysUse24HourFormat;
    final hour24 = _now.hour;
    final hour = is24Hour ? hour24 : (hour24 % 12 == 0 ? 12 : hour24 % 12);
    final minute = _now.minute.toString().padLeft(2, '0');
    final second = _now.second.toString().padLeft(2, '0');
    final accent = Theme.of(context).colorScheme.primary;
    final blink = _now.millisecond < 500;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: .12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: 0.5,
                    color: Colors.white,
                  ),
                  children: [
                    TextSpan(text: '$hour'),
                    TextSpan(
                      text: ':',
                      style: TextStyle(
                        color: blink
                            ? accent
                            : Colors.white.withValues(alpha: .35),
                      ),
                    ),
                    TextSpan(text: minute),
                    TextSpan(
                      text: ':$second',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                    if (!is24Hour)
                      TextSpan(
                        text: hour24 >= 12 ? ' PM' : ' AM',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: .6),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft, freely-roaming glow orbs behind the whole player — an ambient
/// backdrop (à la Spotify's own Canvas/now-playing screens) layered between
/// the Ken Burns artwork and the foreground content. Each orb drifts along
/// its own Lissajous-style loop (independent x/y frequencies) rather than
/// bouncing between two fixed points, so the motion reads as organic
/// floating instead of a mechanical back-and-forth, and gently breathes
/// (scales) as it goes.
class _AmbientOrbs extends StatefulWidget {
  const _AmbientOrbs();

  @override
  State<_AmbientOrbs> createState() => _AmbientOrbsState();
}

class _AmbientOrbsState extends State<_AmbientOrbs>
    with TickerProviderStateMixin {
  // center: resting alignment. amplitude: how far it roams from center.
  // freqX/freqY: independent orbit speeds — different ratios trace a
  // wandering loop instead of a simple circle or straight line. hueOffset
  // is applied to the current track's accent colour (not a fixed colour),
  // so the whole glow palette shifts with whatever's playing.
  static const _specs = [
    (
      duration: 26000,
      size: 260.0,
      hueOffset: 0.0,
      center: Alignment(-0.55, -0.6),
      amplitude: Alignment(0.6, 0.55),
      freqX: 1.0,
      freqY: 1.3,
      phase: 0.0,
    ),
    (
      duration: 32000,
      size: 320.0,
      hueOffset: 40.0,
      center: Alignment(0.6, 0.5),
      amplitude: Alignment(0.65, 0.6),
      freqX: 1.4,
      freqY: 1.0,
      phase: 1.7,
    ),
    (
      duration: 21000,
      size: 230.0,
      hueOffset: -150.0,
      center: Alignment(0.55, -0.55),
      amplitude: Alignment(0.6, 0.65),
      freqX: 0.9,
      freqY: 1.6,
      phase: 3.4,
    ),
    (
      duration: 37000,
      size: 250.0,
      hueOffset: -40.0,
      center: Alignment(-0.6, 0.6),
      amplitude: Alignment(0.55, 0.5),
      freqX: 1.6,
      freqY: 0.8,
      phase: 5.1,
    ),
  ];

  late final _controllers = _specs
      .map(
        (s) => AnimationController(
          vsync: this,
          duration: Duration(milliseconds: s.duration),
        )..repeat(),
      )
      .toList();

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  /// Rotates the current accent's hue by [offsetDegrees], keeping the same
  /// saturation/lightness family so the orbs read as one cohesive palette
  /// (analogous/complementary hues) rather than clashing random colours.
  Color _shiftHue(Color base, double offsetDegrees) {
    final hsl = HSLColor.fromColor(base);
    final saturation = hsl.saturation.clamp(0.55, 0.85);
    final lightness = hsl.lightness.clamp(0.45, 0.65);
    final hue = (hsl.hue + offsetDegrees) % 360;
    return hsl
        .withHue(hue < 0 ? hue + 360 : hue)
        .withSaturation(saturation)
        .withLightness(lightness)
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 65, sigmaY: 65),
        child: Stack(
          children: [
            for (var i = 0; i < _specs.length; i++)
              AnimatedBuilder(
                animation: _controllers[i],
                builder: (context, child) {
                  final spec = _specs[i];
                  final angle = _controllers[i].value * 2 * math.pi;
                  final x =
                      spec.center.x +
                      spec.amplitude.x *
                          math.sin(angle * spec.freqX + spec.phase);
                  final y =
                      spec.center.y +
                      spec.amplitude.y *
                          math.cos(angle * spec.freqY + spec.phase);
                  final breathe =
                      0.85 + 0.18 * math.sin(angle * 0.5 + spec.phase);
                  final color = _shiftHue(accent, spec.hueOffset);

                  return Align(
                    alignment: Alignment(x, y),
                    child: Transform.scale(
                      scale: breathe,
                      child: Container(
                        width: spec.size,
                        height: spec.size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              color.withValues(alpha: .55),
                              color.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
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

/// The curved cover: album art whose bottom edge dips smoothly around a
/// glowing play/pause orb, with glass previous / next buttons on either
/// side just below the edge — the controls read as part of the art.
///
/// Every position is derived from [size] (orb ≈ 27% of the art, dip cut to
/// fit it, skip buttons a fixed gap outside it), so nothing can slide under
/// anything else when the cover resizes — the bug the old fixed-width
/// layout had.
///
/// * Double-tap the art → like (heart burst).
/// * Swipe the art left / right → next / previous.
/// (Breathing and 3D tilt come from the surrounding [_ArtMotion].)
class _CurvedCover extends ConsumerStatefulWidget {
  const _CurvedCover({
    required this.size,
    required this.artwork,
    required this.track,
    required this.playing,
    required this.onSkipNext,
    required this.onSkipPrevious,
  });

  final double size;
  final Uint8List? artwork;
  final core.Track track;
  final bool playing;
  final VoidCallback onSkipNext;
  final VoidCallback onSkipPrevious;

  /// Smallest art the controls fit under (orb + both skip buttons + gaps).
  static const minSize = 220.0;

  static double orbSize(double size) => (size * .27).clamp(70.0, 86.0);
  static const _orbOverlap = .32; // share of the orb tucked into the dip
  static const _skipSize = 50.0;
  static const _skipGap = 14.0; // between orb and each skip button

  /// Total height: the orb hangs below the art.
  static double boxHeight(double size) =>
      size + orbSize(size) * (1 - _orbOverlap);

  @override
  ConsumerState<_CurvedCover> createState() => _CurvedCoverState();
}

class _CurvedCoverState extends ConsumerState<_CurvedCover>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  void _like() {
    HapticFeedback.mediumImpact();
    final favorites = ref.read(localFavoritesProvider.notifier);
    // Double-tap only ever likes (like Instagram); un-like is the heart in
    // the control pill. The burst plays either way as feedback.
    if (!favorites.isFavorite(widget.track.id)) favorites.toggle(widget.track);
    _burst.forward(from: 0);
  }

  void _onSwipeEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v < -400) {
      HapticFeedback.selectionClick();
      widget.onSkipNext();
    } else if (v > 400) {
      HapticFeedback.selectionClick();
      widget.onSkipPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final size = widget.size;
    final orb = _CurvedCover.orbSize(size);
    const skip = _CurvedCover._skipSize;
    final cx = size / 2;
    final orbTop = size - orb * _CurvedCover._orbOverlap;
    final clipper = _ScallopedBottomClipper(
      cornerRadius: size * .08 + 8,
      centerDipHalfWidth: orb / 2 + 42,
      centerDipDepth: orb * _CurvedCover._orbOverlap + 8,
    );
    final skipOffset = orb / 2 + _CurvedCover._skipGap + skip / 2;

    return SizedBox(
      width: size,
      height: _CurvedCover.boxHeight(size),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Accent glow following the curved silhouette.
          Positioned(
            left: 0,
            top: 0,
            width: size,
            height: size,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CurveGlowPainter(clipper: clipper, color: accent),
              ),
            ),
          ),
          // The art itself (gestures live here, not on the buttons).
          Positioned(
            left: 0,
            top: 0,
            width: size,
            height: size,
            child: Semantics(
              image: true,
              label: 'Album art. Double-tap to like, swipe to change track.',
              child: GestureDetector(
                onDoubleTap: _like,
                onHorizontalDragEnd: _onSwipeEnd,
                child: ClipPath(
                  clipper: clipper,
                  child: widget.artwork != null
                      ? Image.memory(
                          widget.artwork!,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                        )
                      : Container(
                          color: AppTheme.surfaceVariant,
                          child: Icon(
                            Icons.music_note_rounded,
                            size: size * .25,
                            color: accent,
                          ),
                        ),
                ),
              ),
            ),
          ),
          // Heart burst on double-tap.
          Positioned(
            left: 0,
            top: 0,
            width: size,
            height: size,
            child: IgnorePointer(
              child: Center(
                child: AnimatedBuilder(
                  animation: _burst,
                  builder: (context, _) {
                    final t = _burst.value;
                    if (t == 0 || t == 1) return const SizedBox.shrink();
                    final scale =
                        Curves.elasticOut.transform((t / .55).clamp(0.0, 1.0)) *
                        (1 + .15 * t);
                    final opacity = t < .6 ? 1.0 : 1 - (t - .6) / .4;
                    return Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: scale,
                        child: Icon(
                          Icons.favorite_rounded,
                          size: size * .3,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: accent.withValues(alpha: .9),
                              blurRadius: 30,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          // Previous / next: just below the edge, a fixed gap outside the orb.
          Positioned(
            left: cx - skipOffset - skip / 2,
            top: size + 4,
            child: _RoundButton(
              label: 'Previous',
              icon: Icons.skip_previous_rounded,
              size: skip,
              iconSize: 26,
              onTap: widget.onSkipPrevious,
            ),
          ),
          Positioned(
            left: cx + skipOffset - skip / 2,
            top: size + 4,
            child: _RoundButton(
              label: 'Next',
              icon: Icons.skip_next_rounded,
              size: skip,
              iconSize: 26,
              onTap: widget.onSkipNext,
            ),
          ),
          // Play / pause orb, nested in the dip.
          Positioned(
            left: cx - orb / 2,
            top: orbTop,
            child: _PlayPauseOrb(
              size: orb,
              playing: widget.playing,
              accent: accent,
              onTap: () =>
                  ref.read(playerControllerProvider.notifier).togglePlayPause(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft accent glow + drop shadow in the exact curved shape of the cover.
class _CurveGlowPainter extends CustomPainter {
  _CurveGlowPainter({required this.clipper, required this.color});

  final _ScallopedBottomClipper clipper;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = clipper.getClip(size);
    canvas.drawPath(
      path.shift(const Offset(0, 16)),
      Paint()
        ..color = color.withValues(alpha: .35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );
    canvas.drawPath(
      path.shift(const Offset(0, 8)),
      Paint()
        ..color = Colors.black.withValues(alpha: .45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  @override
  bool shouldRepaint(_CurveGlowPainter old) =>
      old.color != color || old.clipper.shouldReclip(clipper);
}

/// Cuts the art's bottom edge into one continuous curve that dips smoothly
/// around the play orb. Each half of the dip is a cubic Bézier whose
/// control points keep the tangent horizontal where it meets the flat edge
/// and at the centre, so there's no visible kink.
class _ScallopedBottomClipper extends CustomClipper<Path> {
  const _ScallopedBottomClipper({
    required this.cornerRadius,
    required this.centerDipHalfWidth,
    required this.centerDipDepth,
  });

  final double cornerRadius;
  final double centerDipHalfWidth;
  final double centerDipDepth;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final r = cornerRadius;
    final cx = w / 2;
    final hw = centerDipHalfWidth;

    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(cx + hw, h)
      ..cubicTo(
        cx + hw * 0.65,
        h,
        cx + hw * 0.45,
        h - centerDipDepth,
        cx,
        h - centerDipDepth,
      )
      ..cubicTo(
        cx - hw * 0.45,
        h - centerDipDepth,
        cx - hw * 0.65,
        h,
        cx - hw,
        h,
      )
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  @override
  bool shouldReclip(covariant _ScallopedBottomClipper old) =>
      old.cornerRadius != cornerRadius ||
      old.centerDipHalfWidth != centerDipHalfWidth ||
      old.centerDipDepth != centerDipDepth;
}

/// Frosted round button that squishes on press.
class _RoundButton extends StatefulWidget {
  const _RoundButton({
    required this.label,
    required this.icon,
    required this.size,
    required this.onTap,
    this.iconSize = 22,
  });

  final String label;
  final IconData icon;
  final double size;
  final double iconSize;
  final VoidCallback onTap;

  @override
  State<_RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends State<_RoundButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: ExcludeSemantics(
          child: AnimatedScale(
            scale: _pressed ? .86 : 1,
            duration: Duration(milliseconds: _pressed ? 80 : 300),
            curve: _pressed ? Curves.easeOut : Curves.elasticOut,
            child: GlassSurface(
              borderRadius: BorderRadius.circular(widget.size / 2),
              tint: .22,
              shadow: false,
              child: SizedBox.square(
                dimension: widget.size,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    widget.icon,
                    key: ValueKey(widget.icon),
                    size: widget.iconSize,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Big accent play/pause orb: glows while playing, squishes on press, icon
/// spins between play and pause.
class _PlayPauseOrb extends StatefulWidget {
  const _PlayPauseOrb({
    required this.size,
    required this.playing,
    required this.accent,
    required this.onTap,
  });

  final double size;
  final bool playing;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_PlayPauseOrb> createState() => _PlayPauseOrbState();
}

class _PlayPauseOrbState extends State<_PlayPauseOrb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final iconColor = accent.computeLuminance() > .45
        ? Colors.black87
        : Colors.white;
    return Semantics(
      button: true,
      label: widget.playing ? 'Pause' : 'Play',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.mediumImpact();
          widget.onTap();
        },
        child: ExcludeSemantics(
          child: AnimatedScale(
            scale: _pressed ? .88 : 1,
            duration: Duration(milliseconds: _pressed ? 80 : 340),
            curve: _pressed ? Curves.easeOut : Curves.elasticOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 380),
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color.lerp(accent, Colors.white, .25)!, accent],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: .35)),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: widget.playing ? .6 : .3),
                    blurRadius: widget.playing ? 28 : 14,
                    spreadRadius: widget.playing ? 2 : -2,
                  ),
                ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                transitionBuilder: (child, anim) => RotationTransition(
                  turns: Tween(begin: -.25, end: 0.0).animate(anim),
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: Icon(
                  widget.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  key: ValueKey(widget.playing),
                  size: widget.size * .5,
                  color: iconColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary controls below the progress bar — shuffle/repeat plus Lyrics
/// and Devices (moved down here now that play/skip live on the art card
/// itself and the top bar no longer opens a chooser sheet for them).
class _SecondaryControlsRow extends ConsumerWidget {
  const _SecondaryControlsRow({required this.playerState, required this.track});

  final PlayerUiState playerState;
  final core.Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = Theme.of(context).colorScheme.primary;
    final options = playerState.playerState?.playbackOptions;
    final isShuffling = options?.isShuffling ?? false;
    final repeatMode = options?.repeatMode ?? RepeatMode.off;
    final controller = ref.read(playerControllerProvider.notifier);
    final liked = ref.watch(
      localFavoritesProvider.select((f) => f.containsKey(track.id)),
    );

    return GlassSurface(
      borderRadius: BorderRadius.circular(30),
      tint: .25,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _PillButton(
              icon: Icons.shuffle_rounded,
              label: 'Shuffle',
              active: isShuffling,
              accent: accent,
              onTap: controller.toggleShuffle,
            ),
            _PillButton(
              icon: repeatMode == RepeatMode.track
                  ? Icons.repeat_one_rounded
                  : Icons.repeat_rounded,
              label: 'Repeat',
              active: repeatMode != RepeatMode.off,
              accent: accent,
              onTap: controller.cycleRepeatMode,
            ),
            _PillButton(
              icon: liked
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              label: liked ? 'Unlike' : 'Like',
              active: liked,
              accent: accent,
              onTap: () =>
                  ref.read(localFavoritesProvider.notifier).toggle(track),
            ),
            _PillButton(
              icon: Icons.lyrics_rounded,
              label: 'Lyrics',
              accent: accent,
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const LyricsScreen())),
            ),
            _PillButton(
              icon: Icons.speaker_group_rounded,
              label: 'Devices',
              accent: accent,
              onTap: () => showDevicesSheet(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round button inside the glass control pill: squishes on press, and when
/// [active] glows in the accent colour with a small dot underneath.
class _PillButton extends StatefulWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool active;

  @override
  State<_PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<_PillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final active = widget.active;
    return Semantics(
      button: true,
      toggled: active,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: ExcludeSemantics(
          child: AnimatedScale(
            scale: _pressed ? .85 : 1,
            duration: Duration(milliseconds: _pressed ? 80 : 300),
            curve: _pressed ? Curves.easeOut : Curves.elasticOut,
            child: SizedBox(
              width: 56,
              height: 52,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: active
                          ? accent.withValues(alpha: .22)
                          : Colors.transparent,
                      boxShadow: [
                        if (active)
                          BoxShadow(
                            color: accent.withValues(alpha: .45),
                            blurRadius: 14,
                          ),
                      ],
                    ),
                    child: Icon(
                      widget.icon,
                      size: 21,
                      color: active
                          ? Color.lerp(accent, Colors.white, .3)
                          : Colors.white.withValues(alpha: .75),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.only(top: 2),
                    width: active ? 4 : 0,
                    height: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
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
