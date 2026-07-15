import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

const _lottieAssets = [
  'assets/lottie/Dance cat.json',
  'assets/lottie/Flossy Dance.json',
  'assets/lottie/Cute bear dancing.json',
  'assets/lottie/Piggy Bank - Dancing.json',
  'assets/lottie/_Dancing_ dog 2x20.json',
  'assets/lottie/Death Dance.json',
  'assets/lottie/Tenor.json',
  'assets/lottie/DANCE gau ANI 3.json',
];

/// Decorative dancing-character animation shown alongside the currently
/// playing track's cover art on the Now Playing screen. The animation is
/// chosen by hashing [seed] (the track's URI) — same song always shows the
/// same character, even if you close and reopen the screen, but a
/// different song picks a (likely) different one.
class RandomLottieOverlay extends StatefulWidget {
  const RandomLottieOverlay({
    super.key,
    required this.size,
    required this.isPlaying,
    required this.seed,
    this.borderRadius,
  });

  final double size;
  final bool isPlaying;
  final String seed;
  final BorderRadius? borderRadius;

  @override
  State<RandomLottieOverlay> createState() => _RandomLottieOverlayState();
}

class _RandomLottieOverlayState extends State<RandomLottieOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  String get _asset =>
      _lottieAssets[widget.seed.hashCode.abs() % _lottieAssets.length];

  @override
  void didUpdateWidget(covariant RandomLottieOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      widget.isPlaying ? _controller.repeat() : _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = Lottie.asset(
      // Keying by asset path so switching songs (and thus the asset)
      // rebuilds the Lottie composition instead of reusing a stale one.
      key: ValueKey(_asset),
      _asset,
      controller: _controller,
      fit: BoxFit.cover,
      onLoaded: (composition) {
        _controller.duration = composition.duration;
        if (widget.isPlaying) _controller.repeat();
      },
      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
    );

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: widget.borderRadius != null
          ? ClipRRect(borderRadius: widget.borderRadius!, child: child)
          : child,
    );
  }
}
