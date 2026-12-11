import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'nav_common.dart';

/// Whether the orb's arc is open — the notched mini player watches this to
/// shrink into the orb while it's open and grow back out after.
final orbOpenProvider = StateProvider<bool>((ref) => false);

/// One floating glass orb showing the current tab.
///
/// * **Tap** — springs the tabs out in an arc; tap one (or outside) to
///   choose / fold back.
/// * **Drag out of the orb** (or **long-press** then slide) — the arc opens
///   under your finger, an accent tether follows it, the tab beneath grows
///   with a haptic tick; lift on a tab to switch, lift elsewhere and the
///   arc stays open.
///
/// Smoothness: the arc runs on spring physics (natural overshoot, no
/// keyframes) and nothing animated uses a backdrop blur — the scrim is a
/// cheap radial dim and the tab discs are solid. Only the static orb keeps
/// real glass.
///
/// Geometry comes from the real overlay size, tab count and orb centre, so
/// tabs are evenly spaced, centred on their arc points and kept on screen
/// at any width. AppShell renders this as a full-screen overlay so the arc
/// can extend above the bar area and still receive touches.
class OrbNav extends ConsumerStatefulWidget {
  const OrbNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.bottomPadding,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  /// Distance from the screen bottom to the orb's bottom edge.
  final double bottomPadding;

  /// Space the orb needs in the bottom bar area, so page content can pad
  /// for it.
  static const reservedHeight = 72.0;

  /// Orb diameter, and its gap from the screen's right edge — public so the
  /// mini player can cut a notch exactly around it.
  static const orbSize = 62.0;
  static const rightMargin = 20.0;

  /// How long to hold the orb before the arc opens under your finger.
  /// Half Flutter's default (500ms) — quick, but still clearly a "hold"
  /// rather than a tap.
  static const longPressDuration = Duration(milliseconds: 250);

  @override
  ConsumerState<OrbNav> createState() => _OrbNavState();
}

class _OrbNavState extends ConsumerState<OrbNav>
    with SingleTickerProviderStateMixin {
  // Read in initState, not lazily: if the orb is never opened, a lazy read
  // would first happen in dispose(), where `ref` is already unusable.
  late final StateController<bool> _openState;

  @override
  void initState() {
    super.initState();
    _openState = ref.read(orbOpenProvider.notifier);
  }

  /// Publishes open/closed for the mini player.
  void _publishOpen(bool open) {
    if (_openState.state != open) _openState.state = open;
  }

  static const _orbSize = OrbNav.orbSize;
  static const _rightMargin = OrbNav.rightMargin;
  static const _itemSize = 54.0; // tab disc
  static const _itemBoxWidth = 64.0; // disc (54) + a little; fits label
  static const _itemBoxHeight = 77.0; // disc 54 + gap 5 + label ~16, +2 spare
  static const _edgeMargin = 12.0;

  /// Centre-to-centre distance between neighbouring tabs. Each tab is a
  /// disc with its label hanging below; diagonal neighbours sit ~45° apart,
  /// so this must cover the tab box's height on both axes (≈ 77 / sin 45°)
  /// or labels crowd the next disc — at 72 they visibly did.
  static const _minSpacing = 110.0;

  /// Slightly under-damped: a small, quick overshoot, then rest.
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 320,
    damping: 24,
  );

  /// Unbounded so the spring can overshoot past 1 (the "pop").
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
  );

  bool _isOpen = false;
  bool _pressed = false;

  /// Tab under the finger while dragging / long-press sliding.
  int? _hover;

  /// Finger position (overlay coordinates) while dragging, for the tether.
  Offset? _finger;

  // --- Geometry ---------------------------------------------------------

  Offset _orbCenter(Size size) => Offset(
    size.width - _rightMargin - _orbSize / 2,
    size.height - widget.bottomPadding - _orbSize / 2,
  );

  /// Large enough for [_minSpacing] between tabs over a 90° sweep, capped
  /// so the leftmost/topmost tab stays on screen.
  double _radius(Size size) {
    final n = kNavItems.length;
    final c = _orbCenter(size);
    final needed = _minSpacing * (n - 1) / (math.pi / 2);
    final maxLeft = c.dx - _itemBoxWidth / 2 - _edgeMargin;
    final maxUp = c.dy - _itemBoxHeight / 2 - _edgeMargin;
    return needed.clamp(96.0, math.min(maxLeft, maxUp));
  }

  /// Angle of tab [i]: straight left (180°) to straight up (90°), evenly.
  double _angle(int i) =>
      math.pi - (math.pi / 2) * (i / (kNavItems.length - 1));

  Offset _itemCenter(int i, Size size, double progress) {
    final r = _radius(size) * progress;
    final c = _orbCenter(size);
    return Offset(
      c.dx + math.cos(_angle(i)) * r,
      c.dy - math.sin(_angle(i)) * r,
    );
  }

  /// Per-tab progress: staggered start, follows the spring (so it can go
  /// slightly past 1 for the overshoot).
  double _itemProgress(int i) {
    final delay = i / kNavItems.length * .25;
    return ((_controller.value - delay) / (1 - delay)).clamp(0.0, 1.2);
  }

  int? _hitItem(Offset local, Size size) {
    int? best;
    var bestDist = _itemBoxWidth * .75; // generous touch radius
    for (var i = 0; i < kNavItems.length; i++) {
      final d = (_itemCenter(i, size, 1) - local).distance;
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  // --- Open / close -----------------------------------------------------

  void _openMenu() {
    if (_isOpen) return;
    setState(() => _isOpen = true);
    _publishOpen(true);
    _controller.animateWith(SpringSimulation(_spring, _controller.value, 1, 0));
  }

  void _close() {
    if (!_isOpen && _controller.value == 0) return;
    setState(() {
      _isOpen = false;
      _hover = null;
      _finger = null;
    });
    _publishOpen(false);
    _controller.animateTo(
      0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInCubic,
    );
  }

  void _toggle() {
    HapticFeedback.mediumImpact();
    _isOpen ? _close() : _openMenu();
  }

  void _pick(int i) {
    HapticFeedback.selectionClick();
    widget.onSelect(i);
    _close();
  }

  // --- Drag / long-press slide -----------------------------------------

  void _beginSlide({required bool heavy}) {
    heavy ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
    _openMenu();
  }

  void _slideTo(Offset local, Size size) {
    final hit = _hitItem(local, size);
    if (hit != _hover && hit != null) HapticFeedback.selectionClick();
    setState(() {
      _hover = hit;
      _finger = local;
    });
  }

  void _endSlide() {
    final hit = _hover;
    if (hit != null) {
      _pick(hit);
    } else {
      setState(() {
        _hover = null;
        _finger = null;
      }); // stay open for tapping
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    // E.g. switching nav style while open: don't leave the mini player
    // minimised. Deferred — providers can't change during tree teardown.
    if (_isOpen) {
      final openState = _openState;
      Future.microtask(() {
        try {
          openState.state = false;
        } catch (_) {
          // The whole app (and its providers) went away too — nothing to do.
        }
      });
    }
    super.dispose();
  }

  // --- Build ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final active = readableAccent(accent);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final orb = _orbCenter(size);
        final orbTopLeft = orb - const Offset(_orbSize / 2, _orbSize / 2);
        // Gesture positions arrive relative to the orb; convert to overlay
        // coordinates for hit-testing the arc.
        Offset toOverlay(Offset local) => local + orbTopLeft;

        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value.clamp(0.0, 1.0);
            return Stack(
              // Keys keep each layer's element (and gesture state) stable
              // as layers appear/disappear; without them the orb's
              // GestureDetector was rebuilt as the arc opened, cancelling
              // an in-progress drag.
              children: [
                if (t > 0)
                  Positioned.fill(
                    key: const ValueKey('orb-scrim'),
                    child: GestureDetector(
                      onTap: _close,
                      child: CustomPaint(
                        painter: _ScrimPainter(
                          center: orb,
                          progress: t,
                          accent: accent,
                          arcRadius: _radius(size),
                          finger: _finger,
                        ),
                      ),
                    ),
                  ),
                for (var i = 0; i < kNavItems.length; i++)
                  _buildItem(i, size, accent, active),
                Positioned(
                  key: const ValueKey('orb-button'),
                  left: orbTopLeft.dx,
                  top: orbTopLeft.dy,
                  width: _orbSize,
                  height: _orbSize,
                  // RawGestureDetector rather than GestureDetector: it's the
                  // only way to give the long-press a custom duration
                  // (GestureDetector is fixed at Flutter's 500ms).
                  child: RawGestureDetector(
                    behavior: HitTestBehavior.opaque,
                    gestures: {
                      TapGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            TapGestureRecognizer
                          >(TapGestureRecognizer.new, (r) {
                            r.onTapDown = (_) =>
                                setState(() => _pressed = true);
                            r.onTapCancel = () =>
                                setState(() => _pressed = false);
                            r.onTapUp = (_) => setState(() => _pressed = false);
                            r.onTap = _toggle;
                          }),
                      // Drag straight out of the orb — opens immediately.
                      PanGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            PanGestureRecognizer
                          >(PanGestureRecognizer.new, (r) {
                            r.onStart = (_) {
                              setState(() => _pressed = false);
                              _beginSlide(heavy: false);
                            };
                            r.onUpdate = (d) =>
                                _slideTo(toOverlay(d.localPosition), size);
                            r.onEnd = (_) => _endSlide();
                          }),
                      // Or hold still (briefly), then slide.
                      LongPressGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            LongPressGestureRecognizer
                          >(
                            () => LongPressGestureRecognizer(
                              duration: OrbNav.longPressDuration,
                            ),
                            (r) {
                              r.onLongPressStart = (_) {
                                setState(() => _pressed = false);
                                _beginSlide(heavy: true);
                              };
                              r.onLongPressMoveUpdate = (d) =>
                                  _slideTo(toOverlay(d.localPosition), size);
                              r.onLongPressEnd = (_) => _endSlide();
                            },
                          ),
                    },
                    child: _buildOrb(t, accent, active),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildItem(int i, Size size, Color accent, Color active) {
    final p = _itemProgress(i);
    final center = _itemCenter(i, size, p);
    final selected = i == widget.currentIndex;
    final hovered = i == _hover;
    final lit = selected || hovered;
    final item = kNavItems[i];
    final fade = p.clamp(0.0, 1.0);

    return Positioned(
      key: ValueKey('orb-item-$i'),
      left: center.dx - _itemBoxWidth / 2,
      // Disc centred on the arc point; the label hangs below it.
      top: center.dy - _itemSize / 2,
      width: _itemBoxWidth,
      height: _itemBoxHeight,
      child: IgnorePointer(
        ignoring: fade < .6,
        child: Opacity(
          opacity: fade,
          child: Semantics(
            button: true,
            selected: selected,
            label: item.label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _pick(i),
              child: ExcludeSemantics(
                child: Transform.scale(
                  // Grows in from the orb; hovered tab pops bigger.
                  scale: (.4 + .6 * p) * (hovered ? 1.25 : 1),
                  alignment: const Alignment(0, -.3),
                  child: Column(
                    children: [
                      _TabDisc(
                        icon: lit ? item.activeIcon : item.icon,
                        accent: accent,
                        active: active,
                        hovered: hovered,
                        selected: selected,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: lit ? active : Colors.white,
                          shadows: const [
                            Shadow(color: Colors.black87, blurRadius: 8),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrb(double t, Color accent, Color active) {
    final item = kNavItems[widget.currentIndex];
    return Semantics(
      button: true,
      label: _isOpen ? 'Close navigation' : 'Open navigation',
      child: ExcludeSemantics(
        child: AnimatedScale(
          // Squish on press, springy release.
          scale: _pressed ? .88 : 1,
          duration: Duration(milliseconds: _pressed ? 90 : 320),
          curve: _pressed ? Curves.easeOut : Curves.elasticOut,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: .35 + .3 * t),
                  blurRadius: 22 + 12 * t,
                  spreadRadius: -2 + 3 * t,
                ),
              ],
            ),
            child: GlassSurface(
              borderRadius: BorderRadius.circular(_orbSize / 2),
              tint: .2,
              child: Center(
                // Current-tab icon spins into a close icon (and back).
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, anim) => RotationTransition(
                    turns: Tween(begin: -.25, end: 0.0).animate(anim),
                    child: ScaleTransition(scale: anim, child: child),
                  ),
                  child: Icon(
                    _isOpen ? Icons.close_rounded : item.activeIcon,
                    key: ValueKey(_isOpen ? 'close' : item.label),
                    color: active,
                    size: 28,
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

/// Solid, glassy-looking tab disc (no backdrop blur — cheap to animate).
class _TabDisc extends StatelessWidget {
  const _TabDisc({
    required this.icon,
    required this.accent,
    required this.active,
    required this.hovered,
    required this.selected,
  });

  final IconData icon;
  final Color accent;
  final Color active;
  final bool hovered;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final lit = hovered || selected;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      width: _OrbNavState._itemSize,
      height: _OrbNavState._itemSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: lit
              ? [
                  Color.lerp(
                    accent,
                    Colors.white,
                    .15,
                  )!.withValues(alpha: hovered ? .95 : .55),
                  accent.withValues(alpha: hovered ? .85 : .4),
                ]
              : const [Color(0xF0343434), Color(0xF01E1E1E)],
        ),
        border: Border.all(
          color: lit
              ? Colors.white.withValues(alpha: .35)
              : Colors.white.withValues(alpha: .12),
        ),
        boxShadow: [
          BoxShadow(
            color: lit
                ? accent.withValues(alpha: hovered ? .7 : .35)
                : Colors.black.withValues(alpha: .4),
            blurRadius: hovered ? 24 : 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        icon,
        color: hovered ? Colors.white : (selected ? active : Colors.white),
      ),
    );
  }
}

/// Spotlight dim centred on the orb, a faint arc track through the tab
/// positions, and the accent tether to the finger while dragging. All
/// vector drawing — cheap per frame, unlike an animated backdrop blur.
class _ScrimPainter extends CustomPainter {
  _ScrimPainter({
    required this.center,
    required this.progress,
    required this.accent,
    required this.arcRadius,
    required this.finger,
  });

  final Offset center;
  final double progress;
  final Color accent;
  final double arcRadius;
  final Offset? finger;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Dim, lighter near the orb so the arc reads as "lit".
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(
            center.dx / size.width * 2 - 1,
            center.dy / size.height * 2 - 1,
          ),
          radius: 1.1,
          colors: [
            accent.withValues(alpha: .18 * progress),
            Colors.black.withValues(alpha: .55 * progress),
            Colors.black.withValues(alpha: .72 * progress),
          ],
          stops: const [0, .45, 1],
        ).createShader(rect),
    );

    // Arc track (180° → 90°) the tabs sit on.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: arcRadius * progress),
      math.pi,
      math.pi / 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .10 * progress),
    );

    // Tether from orb to finger.
    final f = finger;
    if (f != null) {
      canvas.drawLine(
        center,
        f,
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              accent.withValues(alpha: .1),
              accent.withValues(alpha: .8),
            ],
          ).createShader(Rect.fromPoints(center, f)),
      );
      canvas.drawCircle(f, 14, Paint()..color = accent.withValues(alpha: .2));
      canvas.drawCircle(f, 7, Paint()..color = accent.withValues(alpha: .9));
    }
  }

  @override
  bool shouldRepaint(_ScrimPainter old) =>
      old.progress != progress ||
      old.finger != finger ||
      old.center != center ||
      old.accent != accent ||
      old.arcRadius != arcRadius;
}
