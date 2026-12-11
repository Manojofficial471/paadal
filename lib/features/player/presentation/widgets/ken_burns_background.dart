import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Slow, continuous zoom/pan on the blurred album art — stands in for a
/// Canvas-style looping video (which Spotify has no public API for) so the
/// Now Playing background doesn't feel static.
class KenBurnsBackground extends StatefulWidget {
  const KenBurnsBackground({super.key, required this.imageBytes});

  final Uint8List? imageBytes;

  @override
  State<KenBurnsBackground> createState() => _KenBurnsBackgroundState();
}

class _KenBurnsBackgroundState extends State<KenBurnsBackground>
    with SingleTickerProviderStateMixin {
  // Created in initState, not lazily: with no artwork, build() never
  // touches the controller, so a lazy one was first created inside
  // dispose() — on a deactivated element — which throws.
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<Alignment> _alignment;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat(reverse: true);
    final curve = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _scale = Tween(begin: 1.0, end: 1.2).animate(curve);
    _alignment = AlignmentTween(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).animate(curve);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageBytes == null) {
      return Container(color: AppTheme.background);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.scale(
        scale: _scale.value,
        alignment: _alignment.value,
        child: child,
      ),
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
        child: Image.memory(
          widget.imageBytes!,
          fit: BoxFit.cover,
          color: Colors.black.withValues(alpha: 0.45),
          colorBlendMode: BlendMode.darken,
        ),
      ),
    );
  }
}
