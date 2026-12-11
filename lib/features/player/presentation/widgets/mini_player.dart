import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/router/nav/orb_nav.dart' show orbOpenProvider;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../providers/player_providers.dart';
import '../screens/now_playing_screen.dart';
import 'equalizer_bars.dart';

/// Floating glass card above the bottom nav, styled like the nav orb —
/// only renders once there's an active track.
///
/// * Tap or swipe up → [NowPlayingScreen] (Hero on the album art).
/// * Swipe left / right → next / previous; the card follows the finger and
///   springs back.
/// * The play button is a small accent orb that glows while playing.
///
/// With [notchRadius] set (Orb navigation), the right end is cut into a
/// concave circle so the nav orb can sit nested in it, like a docked
/// button: the circle is centred [notchCenterFromRight] from the right
/// edge and vertically centred, and the content stops short of it.
class MiniPlayer extends ConsumerStatefulWidget {
  const MiniPlayer({
    super.key,
    this.notchRadius,
    this.notchCenterFromRight = 0,
  });

  final double? notchRadius;
  final double notchCenterFromRight;

  static const height = 68.0;
  static const cornerRadius = 24.0;

  /// The notched outline: rounded rect minus the notch circle.
  static Path notchedShape(Size size, double radius, double centerFromRight) {
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(cornerRadius),
        ),
      );
    final notch = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width - centerFromRight, size.height / 2),
          radius: radius,
        ),
      );
    return Path.combine(PathOperation.difference, body, notch);
  }

  @override
  ConsumerState<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends ConsumerState<MiniPlayer> {
  static const _height = MiniPlayer.height;
  static const _radius = BorderRadius.all(
    Radius.circular(MiniPlayer.cornerRadius),
  );
  static const _skipDistance = 70.0;

  double _dragX = 0;
  bool _pressed = false;

  void _openPlayer() {
    Navigator.of(context, rootNavigator: true).push(NowPlayingScreen.route());
  }

  void _onHorizontalEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final controller = ref.read(playerControllerProvider.notifier);
    if (_dragX < -_skipDistance || v < -600) {
      HapticFeedback.mediumImpact();
      controller.skipNext();
    } else if (_dragX > _skipDistance || v > 600) {
      HapticFeedback.mediumImpact();
      controller.skipPrevious();
    }
    setState(() => _dragX = 0);
  }

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(playerControllerProvider);
    final track = playerState.playerState?.track;
    if (track == null) return const SizedBox.shrink();

    final accent = Theme.of(context).colorScheme.primary;
    final playing = !playerState.isPaused;
    final progress = playerState.trackDuration.inMilliseconds > 0
        ? (playerState.livePosition.inMilliseconds /
                  playerState.trackDuration.inMilliseconds)
              .clamp(0.0, 1.0)
        : 0.0;
    final notch = widget.notchRadius;
    final GlassShape? shape = notch == null
        ? null
        : (size) =>
              MiniPlayer.notchedShape(size, notch, widget.notchCenterFromRight);
    // Content stops a little short of the notch.
    final rightInset = notch == null
        ? 10.0
        : widget.notchCenterFromRight + notch + 6;
    // How far a swipe has gone toward triggering a skip (0..1).
    final swipe = (_dragX.abs() / _skipDistance).clamp(0.0, 1.0);

    final card = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: _openPlayer,
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -250) _openPlayer();
      },
      onHorizontalDragStart: (_) => setState(() => _pressed = false),
      onHorizontalDragUpdate: (d) => setState(() => _dragX += d.delta.dx),
      onHorizontalDragEnd: _onHorizontalEnd,
      child: AnimatedSlide(
        // Follows the finger 1:1 while dragging (rubber-banded), springs
        // back on release.
        offset: Offset(_dragX * .55 / 360, 0),
        duration: Duration(milliseconds: _dragX == 0 ? 380 : 0),
        curve: Curves.easeOutBack,
        child: AnimatedScale(
          scale: _pressed ? .97 : 1,
          duration: Duration(milliseconds: _pressed ? 90 : 300),
          curve: _pressed ? Curves.easeOut : Curves.elasticOut,
          child: CustomPaint(
            // Accent glow, like the orb's — a bit brighter while playing —
            // in the card's actual (possibly notched) outline.
            painter: _GlowPainter(
              shape: shape,
              color: accent.withValues(alpha: playing ? .30 : .16),
            ),
            child: GlassSurface(
              borderRadius: _radius,
              shape: shape,
              tint: .2,
              child: SizedBox(
                height: _height,
                child: Stack(
                  children: [
                    // Accent wash from the artwork side.
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              accent.withValues(alpha: .16),
                              accent.withValues(alpha: 0),
                            ],
                            stops: const [0, .6],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(10, 0, rightInset, 2),
                      child: Row(
                        children: [
                          _Artwork(bytes: playerState.artwork, accent: accent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Opacity(
                              // Text fades a little as a swipe commits.
                              opacity: 1 - .4 * swipe,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    track.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    track.artist.name ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          EqualizerBars(isPlaying: playing, height: 16),
                          const SizedBox(width: 10),
                          _PlayOrb(
                            playing: playing,
                            accent: accent,
                            onTap: () => ref
                                .read(playerControllerProvider.notifier)
                                .togglePlayPause(),
                          ),
                        ],
                      ),
                    ),
                    // Glowing progress line along the bottom edge.
                    Positioned(
                      left: 18,
                      right: rightInset + 8,
                      bottom: 0,
                      height: 2.5,
                      child: _ProgressLine(progress: progress, accent: accent),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (notch == null) return card;

    // Orb open → the card is drawn into the orb (shrinks toward it and
    // fades); orb closed → it grows back out. Scaled rather than resized,
    // so the contents never get squeezed into an overflow.
    final orbOpen = ref.watch(orbOpenProvider);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: orbOpen ? 1 : 0),
      duration: Duration(milliseconds: orbOpen ? 300 : 460),
      curve: orbOpen ? Curves.easeInCubic : Curves.easeOutCubic,
      // The notch is empty space visually, but the card's touch area is a
      // full rectangle — sitting over the nav orb, it swallowed the orb's
      // taps (opening Now Playing instead). Let touches in it through.
      child: _PassThroughCircle(
        radius: notch,
        centerFromRight: widget.notchCenterFromRight,
        child: card,
      ),
      builder: (context, t, child) {
        if (t >= .999) return const SizedBox(height: _height);
        return IgnorePointer(
          ignoring: t > .01,
          child: Opacity(
            opacity: (1 - t * 1.25).clamp(0.0, 1.0),
            child: Transform(
              // Collapse toward the orb's side.
              alignment: Alignment.centerRight,
              transform: Matrix4.diagonal3Values(
                1 - .85 * t, // width
                1 - .45 * t, // height
                1,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Ignores hit tests inside a circle (centred [centerFromRight] in from the
/// right edge, vertically centred) so whatever is underneath gets them.
class _PassThroughCircle extends SingleChildRenderObjectWidget {
  const _PassThroughCircle({
    required this.radius,
    required this.centerFromRight,
    required super.child,
  });

  final double radius;
  final double centerFromRight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPassThroughCircle(radius, centerFromRight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPassThroughCircle renderObject,
  ) {
    renderObject
      ..radius = radius
      ..centerFromRight = centerFromRight;
  }
}

class _RenderPassThroughCircle extends RenderProxyBox {
  _RenderPassThroughCircle(this.radius, this.centerFromRight);

  double radius;
  double centerFromRight;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final center = Offset(size.width - centerFromRight, size.height / 2);
    if ((position - center).distance <= radius) return false;
    return super.hitTest(result, position: position);
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.bytes, required this.accent});

  final Uint8List? bytes;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final art = bytes;
    return Hero(
      tag: 'player-cover',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .4),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: art != null
              ? Image.memory(
                  art,
                  width: 46,
                  height: 46,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                )
              : Container(
                  width: 46,
                  height: 46,
                  color: AppTheme.surfaceVariant,
                  child: Icon(
                    Icons.music_note_rounded,
                    size: 20,
                    color: accent,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Small accent orb: glows while playing, squishes on press, and the icon
/// spins between play and pause.
class _PlayOrb extends StatefulWidget {
  const _PlayOrb({
    required this.playing,
    required this.accent,
    required this.onTap,
  });

  final bool playing;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_PlayOrb> createState() => _PlayOrbState();
}

class _PlayOrbState extends State<_PlayOrb> {
  static const _size = 46.0;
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
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? .86 : 1,
          duration: Duration(milliseconds: _pressed ? 80 : 320),
          curve: _pressed ? Curves.easeOut : Curves.elasticOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.lerp(accent, Colors.white, .2)!, accent],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: .3)),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: widget.playing ? .65 : .3),
                  blurRadius: widget.playing ? 18 : 10,
                  spreadRadius: widget.playing ? 1 : -1,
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
                widget.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(widget.playing),
                color: iconColor,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thin accent progress line with a soft glow and a bright head.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress, required this.accent});

  final double progress;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth * progress;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: w,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(
                    colors: [
                      accent.withValues(alpha: .6),
                      Color.lerp(accent, Colors.white, .3)!,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: .7),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Soft glow in the card's outline (rounded or notched).
class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.shape, required this.color});

  final GlassShape? shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path =
        shape?.call(size) ??
        (Path()..addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            const Radius.circular(MiniPlayer.cornerRadius),
          ),
        ));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) => true;
}
