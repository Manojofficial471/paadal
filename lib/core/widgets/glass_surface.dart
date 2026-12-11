import 'dart:ui';
import 'package:flutter/material.dart';

/// Builds a glass panel's outline for a given size (for shapes a
/// [BorderRadius] can't describe, like a notched mini player).
typedef GlassShape = Path Function(Size size);

/// Frosted-glass panel shared by the nav styles, the mini player and the
/// player controls. Layers, bottom to top:
///  1. drop shadow — outside the clip, or the clip would cut it off;
///  2. backdrop blur + saturation boost, so colours scrolling underneath
///     glow through instead of turning grey;
///  3. a faint top-lit tint (keeps icons legible over bright artwork);
///  4. a 1px rim, brighter on top, like light catching glass.
///
/// The outline is a rounded rectangle ([borderRadius]) unless [shape] is
/// given, in which case every layer follows that path instead.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(33)),
    this.shape,
    this.blur = 28,
    this.tint = .28,
    this.shadow = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final GlassShape? shape;
  final double blur;

  /// Opacity of the dark base layer (higher = more legible, less clear).
  final double tint;
  final bool shadow;

  Path _outline(Size size) =>
      shape?.call(size) ??
      (Path()..addRRect(borderRadius.toRRect(Offset.zero & size)));

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: shadow ? _GlassShadowPainter(_outline) : null,
      child: ClipPath(
        clipper: _OutlineClipper(_outline, shape == null ? borderRadius : null),
        child: BackdropFilter(
          filter: ImageFilter.compose(
            outer: const ColorFilter.matrix(_saturate),
            inner: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          ),
          child: CustomPaint(
            painter: _GlassFillPainter(_outline, tint),
            foregroundPainter: _GlassRimPainter(_outline),
            child: child,
          ),
        ),
      ),
    );
  }

  /// ~1.5x luminance-preserving saturation applied to the blurred backdrop
  /// — the "vibrancy" that makes iOS-style glass look alive.
  static const List<double> _saturate = [
    1.394, -0.358, -0.036, 0, 0, //
    -0.106, 1.142, -0.036, 0, 0, //
    -0.106, -0.358, 1.464, 0, 0, //
    0, 0, 0, 1, 0, //
  ];
}

class _OutlineClipper extends CustomClipper<Path> {
  _OutlineClipper(this.outline, this.radius);

  final GlassShape outline;

  /// Set for plain rounded rects, so reclipping only happens on change.
  final BorderRadius? radius;

  @override
  Path getClip(Size size) => outline(size);

  @override
  bool shouldReclip(_OutlineClipper old) =>
      radius == null || old.radius != radius;
}

class _GlassShadowPainter extends CustomPainter {
  _GlassShadowPainter(this.outline);

  final GlassShape outline;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      outline(size).shift(const Offset(0, 14)),
      Paint()
        ..color = Colors.black.withValues(alpha: .40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
  }

  @override
  bool shouldRepaint(_GlassShadowPainter old) => true;
}

class _GlassFillPainter extends CustomPainter {
  _GlassFillPainter(this.outline, this.tint);

  final GlassShape outline;
  final double tint;

  @override
  void paint(Canvas canvas, Size size) {
    final path = outline(size);
    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: tint),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: .12),
            Colors.white.withValues(alpha: .04),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassFillPainter old) => old.tint != tint;
}

class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter(this.outline);

  final GlassShape outline;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(
      outline(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 // half of it falls outside the clip → ~1px
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: .30),
            Colors.white.withValues(alpha: .06),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassRimPainter old) => true;
}
