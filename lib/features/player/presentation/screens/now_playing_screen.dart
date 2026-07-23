import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shake/shake.dart';
import 'package:spotify_sdk/models/player_options.dart' show RepeatMode;
import 'package:spotify_sdk/models/track.dart' as sdk;
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../core/models/track.dart' as core;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/random_lottie_overlay.dart';
import '../../../home/presentation/providers/home_providers.dart';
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
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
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

  // Tapping the decorative dancing character hides it; once hidden, only a
  // physical shake brings it back (not another tap) — a small easter egg
  // rather than a normal toggle.
  bool _lottieHidden = false;
  ShakeDetector? _shakeDetector;

  void _hideLottie() {
    if (_lottieHidden) return;
    setState(() => _lottieHidden = true);
    _shakeDetector ??= ShakeDetector.waitForStart(
      onPhoneShake: (_) => _showLottie(),
    );
    _shakeDetector!.startListening();
  }

  void _showLottie() {
    if (!_lottieHidden) return;
    setState(() => _lottieHidden = false);
    _shakeDetector?.stopListening();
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
    _shakeDetector?.stopListening();
    super.dispose();
  }

  void _skipNext() {
    print("button has been pressed");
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

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          KenBurnsBackground(imageBytes: playerState.artwork),
          if (isLandscape) const _AmbientOrbs(),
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
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Placeholder decorative touch — a
                                // small random dancing character above
                                // the cover, not covering it. Tapping
                                // it hides it; shaking the phone is
                                // the only way to bring it back.
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (!_lottieHidden)
                                        GestureDetector(
                                          onTap: _hideLottie,
                                          child: RandomLottieOverlay(
                                            size: 100,
                                            isPlaying: !playerState.isPaused,
                                            seed: track.uri,
                                          ),
                                        )
                                      else
                                        const SizedBox(width: 100, height: 100),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _AlbumArtCard(
                                  track: track,
                                  playerState: playerState,
                                  onSkipNext: _skipNext,
                                  onSkipPrevious: _skipPrevious,
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  track.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(fontSize: 22),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  track.artist.name ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 20),
                                PlaybackProgressBar(
                                  position: playerState.livePosition,
                                  duration: playerState.trackDuration,
                                  onSeekEnd: (position) => ref
                                      .read(playerControllerProvider.notifier)
                                      .seek(position),
                                ),
                                const SizedBox(height: 8),
                                _SecondaryControlsRow(playerState: playerState),
                                const SizedBox(height: 24),
                                const _NextUpRow(),
                              ],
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

/// The reference design's "record sleeve" card: cover art with two shallow
/// bites cut from its bottom corners (nesting the previous/next buttons) and
/// a deeper one at bottom-centre (nesting play/pause), so the transport
/// controls read as part of the art itself instead of a separate row below
/// it. Add-to-queue and like sit as small dark badges over the top corners.
class _AlbumArtCard extends ConsumerWidget {
  const _AlbumArtCard({
    required this.track,
    required this.playerState,
    required this.onSkipNext,
    required this.onSkipPrevious,
  });

  final sdk.Track track;
  final PlayerUiState playerState;
  final VoidCallback onSkipNext;
  final VoidCallback onSkipPrevious;

  static const _maxSize = 300.0;
  static const _sideButtonSize = 38.0;
  static const _playButtonSize = 92.0;
  static const _sideButtonGap = 20.0;

  // Fraction of the play button's own height that tucks up above the
  // card's bottom edge — sets the baseline for how deep the centre notch
  // needs to be so the cut and the button stay lined up with no visible
  // gap between them. _notchDepthPadding trims that back down (a shallower
  // valley), while _notchWidthPadding widens the curve's base independently
  // of how deep it dips.
  static const _overlapFraction = 0.28;
  static const _notchDepthPadding = 6.0;
  static const _notchWidthPadding = 46.0;

  // Skip buttons rest below the card, not tucked into any notch — no
  // overlap, plus a small explicit drop so they read as clearly separate
  // from the card's rounded corner rather than touching it.
  static const _sideOverlapFraction = 0.0;
  static const _sideButtonDrop = 6.0;

  // Carousel peeks — a sliver of the previous/next track's art shown just
  // outside the main card's edges, like the next/previous page of a
  // carousel. Short of full card height so they never reach down into the
  // skip-button row below the card.
  static const _peekWidth = 28.0;
  static const _peekHeightInset = 24.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerControllerProvider.notifier);
    final coreTrack = core.Track(
      id: track.uri.split(':').last,
      name: track.name,
      artistNames: track.artist.name ?? '',
      albumName: track.album.name ?? '',
      durationMs: track.duration,
      uri: track.uri,
    );

    final nextTrack = ref.watch(queueProvider).valueOrNull?.firstOrNull;
    final previousTrack = ref
        .watch(recentlyPlayedProvider)
        .valueOrNull
        ?.firstOrNull;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardSize = constraints.maxWidth < _maxSize
            ? constraints.maxWidth
            : _maxSize;
        final peekHeight = cardSize - _peekHeightInset * 2;
        // How far below the flat edge each button's *bottom* sits — with
        // overlapFraction of the button tucked up above the edge, the rest
        // ((1 - overlapFraction) of its height) hangs below.
        final sideButtonBottom =
            _sideButtonSize * (1 - _sideOverlapFraction) + _sideButtonDrop;
        final playButtonBottom = _playButtonSize * (1 - _overlapFraction);
        final centerNotchDepth =
            _playButtonSize * _overlapFraction + _notchDepthPadding;
        // Side buttons sit just outside the play button, not tucked into
        // their own notches — only the centre dip is cut from the card.
        final sideButtonInset =
            cardSize / 2 -
            _playButtonSize / 2 -
            _sideButtonGap -
            _sideButtonSize;

        // The card, its peeking neighbours, and its overflowing buttons all
        // need to live inside one box sized to actually contain them —
        // Positioned children painted outside a Stack's own bounds (even
        // with clipBehavior: Clip.none) are visible but NOT hit-testable,
        // since Flutter's hit-testing rejects a point before it reaches
        // children positioned beyond the parent's declared size. So instead
        // of a cardSize x cardSize box with buttons overflowing past its
        // edges, the box itself is grown to the full visual extent, and the
        // card/buttons are positioned inside it (offset by xInset/bottomLift
        // instead of relying on overflow).
        final xInset = _peekWidth;
        final bottomLift = playButtonBottom;
        final boxWidth = cardSize + xInset * 2;
        final boxHeight = cardSize + bottomLift;

        return Center(
          child: SizedBox(
            width: boxWidth,
            height: boxHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (previousTrack?.imageUrl != null)
                  Positioned(
                    left: 0,
                    top: _peekHeightInset,
                    width: _peekWidth,
                    height: peekHeight,
                    child: _PeekCard(
                      imageUrl: previousTrack!.imageUrl!,
                      roundedSide: HorizontalSide.left,
                      onTap: onSkipPrevious,
                    ),
                  ),
                if (nextTrack?.imageUrl != null)
                  Positioned(
                    right: 0,
                    top: _peekHeightInset,
                    width: _peekWidth,
                    height: peekHeight,
                    child: _PeekCard(
                      imageUrl: nextTrack!.imageUrl!,
                      roundedSide: HorizontalSide.right,
                      onTap: onSkipNext,
                    ),
                  ),
                Positioned(
                  left: xInset,
                  top: 0,
                  width: cardSize,
                  height: cardSize,
                  child: GestureDetector(
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity < -250) {
                        onSkipNext();
                      } else if (velocity > 250) {
                        onSkipPrevious();
                      }
                    },
                    child: Hero(
                      tag: 'player-cover',
                      child: ClipPath(
                        clipper: _ScallopedBottomClipper(
                          cornerRadius: 40,
                          centerDipHalfWidth:
                              _playButtonSize / 2 + _notchWidthPadding,
                          centerDipDepth: centerNotchDepth,
                        ),
                        child: SizedBox(
                          width: cardSize,
                          height: cardSize,
                          child: playerState.artwork != null
                              ? Image.memory(
                                  playerState.artwork!,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: AppTheme.surfaceVariant,
                                  child: const Icon(
                                    Icons.music_note_rounded,
                                    size: 64,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 16,
                  right: 16 + xInset,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xCC1A1A1A),
                    ),
                    child: Center(
                      child: LikeButton(track: coreTrack, size: 18),
                    ),
                  ),
                ),
                Positioned(
                  bottom: bottomLift - sideButtonBottom,
                  left: sideButtonInset + xInset,
                  child: _CircleIconButton(
                    icon: Icons.skip_previous_rounded,
                    size: _sideButtonSize,
                    onTap: onSkipPrevious,
                  ),
                ),
                Positioned(
                  bottom: bottomLift - sideButtonBottom,
                  right: sideButtonInset + xInset,
                  child: _CircleIconButton(
                    icon: Icons.skip_next_rounded,
                    size: _sideButtonSize,
                    onTap: onSkipNext,
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: cardSize / 2 - _playButtonSize / 2 + xInset,
                  child: _CircleIconButton(
                    icon: playerState.isPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    size: _playButtonSize,
                    onTap: controller.togglePlayPause,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum HorizontalSide { left, right }

/// A sliver of the neighbouring track's art peeking out from behind the
/// main [_AlbumArtCard], hinting at a carousel of prev/current/next cards.
/// Rounded only on its outer edge (the one further from the main card) so
/// it reads as tucked underneath rather than a separate floating chip, and
/// dimmed so it doesn't compete with the card in focus. Tapping it skips to
/// that track.
class _PeekCard extends StatelessWidget {
  const _PeekCard({
    required this.imageUrl,
    required this.roundedSide,
    required this.onTap,
  });

  final String imageUrl;
  final HorizontalSide roundedSide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = const Radius.circular(28);
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.horizontal(
          left: roundedSide == HorizontalSide.left ? radius : Radius.zero,
          right: roundedSide == HorizontalSide.right ? radius : Radius.zero,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(imageUrl: imageUrl, fit: BoxFit.cover),
            Container(color: Colors.black.withValues(alpha: .45)),
          ],
        ),
      ),
    );
  }
}

/// Clips a rounded-rect down to the scalloped card shape — the bottom edge
/// is one continuous curve that rises smoothly into a shallow valley around
/// the play button (see [_AlbumArtCard._overlapFraction] for how deep),
/// rather than a circle punched out of a straight edge. Each half of the
/// valley is a single cubic Bézier whose control points keep the tangent
/// horizontal both where it meets the flat edge and at the centre peak, so
/// the whole bottom reads as one soft wave with no sharp kinks where the
/// cut would otherwise meet the straight edge.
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
  bool shouldReclip(covariant _ScallopedBottomClipper oldClipper) =>
      oldClipper.cornerRadius != cornerRadius ||
      oldClipper.centerDipHalfWidth != centerDipHalfWidth ||
      oldClipper.centerDipDepth != centerDipDepth;
}

/// Small dark circular icon button used for the badges/transport buttons
/// nested into [_AlbumArtCard].
class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    this.size = 44,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xE61A1A1A),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: Colors.white, size: size * 0.5),
        ),
      ),
    );
  }
}

/// Secondary controls below the progress bar — shuffle/repeat plus Lyrics
/// and Devices (moved down here now that play/skip live on the art card
/// itself and the top bar no longer opens a chooser sheet for them).
class _SecondaryControlsRow extends ConsumerWidget {
  const _SecondaryControlsRow({required this.playerState});

  final PlayerUiState playerState;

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
        IconButton(
          iconSize: 22,
          icon: const Icon(Icons.graphic_eq_rounded),
          tooltip: 'Lyrics',
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const LyricsScreen())),
        ),
        IconButton(
          iconSize: 22,
          icon: const Icon(Icons.volume_up_rounded),
          tooltip: 'Devices',
          onPressed: () => showDevicesSheet(context),
        ),
      ],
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
