import 'package:flutter/material.dart';

/// Small animated equalizer bars — bounce continuously while [isPlaying],
/// freeze mid-height when paused. Each bar runs its own controller with a
/// different duration/phase so they don't move in lockstep.
class EqualizerBars extends StatefulWidget {
  const EqualizerBars({
    super.key,
    required this.isPlaying,
    this.color = Colors.white,
    this.barWidth = 3,
    this.height = 16,
  });

  final bool isPlaying;
  final Color color;
  final double barWidth;
  final double height;

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars>
    with TickerProviderStateMixin {
  static const _durations = [420, 620, 500, 560];

  late final List<AnimationController> _controllers = _durations
      .map((ms) => AnimationController(
            vsync: this,
            duration: Duration(milliseconds: ms),
          ))
      .toList();

  @override
  void initState() {
    super.initState();
    if (widget.isPlaying) _playAll();
  }

  @override
  void didUpdateWidget(covariant EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      widget.isPlaying ? _playAll() : _pauseAll();
    }
  }

  void _playAll() {
    for (final c in _controllers) {
      c.repeat(reverse: true);
    }
  }

  void _pauseAll() {
    for (final c in _controllers) {
      c.stop();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final controller in _controllers) ...[
            AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                final t = widget.isPlaying ? controller.value : 0.35;
                return Container(
                  width: widget.barWidth,
                  height: widget.height * (0.25 + t * 0.75),
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              },
            ),
            if (controller != _controllers.last) SizedBox(width: widget.barWidth),
          ],
        ],
      ),
    );
  }
}
