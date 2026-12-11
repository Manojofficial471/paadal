import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/utils/duration_formatter.dart';

/// Glowing accent scrubber. Drag (or tap) anywhere on the track to seek:
/// while dragging the thumb swells, the track thickens, and a time bubble
/// floats above the finger. The displayed position follows the drag and
/// [onSeekEnd] fires once on release.
class PlaybackProgressBar extends StatefulWidget {
  const PlaybackProgressBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeekEnd,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeekEnd;

  @override
  State<PlaybackProgressBar> createState() => _PlaybackProgressBarState();
}

class _PlaybackProgressBarState extends State<PlaybackProgressBar> {
  static const _hitHeight = 36.0; // generous vertical touch target
  static const _horizontalPad = 16.0;

  /// 0..1 while the user is scrubbing, else null.
  double? _drag;

  bool get _enabled => widget.duration.inMilliseconds > 0;

  double _fractionAt(double dx, double width) =>
      ((dx - _horizontalPad) / (width - _horizontalPad * 2)).clamp(0.0, 1.0);

  void _start(double dx, double width) {
    if (!_enabled) return;
    HapticFeedback.selectionClick();
    setState(() => _drag = _fractionAt(dx, width));
  }

  void _update(double dx, double width) {
    if (_drag == null) return;
    setState(() => _drag = _fractionAt(dx, width));
  }

  void _end() {
    final f = _drag;
    if (f == null) return;
    HapticFeedback.lightImpact();
    widget.onSeekEnd(
      Duration(milliseconds: (f * widget.duration.inMilliseconds).round()),
    );
    setState(() => _drag = null);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final durationMs = widget.duration.inMilliseconds;
    final live = durationMs > 0
        ? (widget.position.inMilliseconds / durationMs).clamp(0.0, 1.0)
        : 0.0;
    final fraction = _drag ?? live;
    final dragging = _drag != null;
    final shownMs = (fraction * durationMs).round();

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final trackWidth = width - _horizontalPad * 2;
            final thumbX = _horizontalPad + trackWidth * fraction;

            return Semantics(
              slider: true,
              label: 'Playback position',
              value: formatTrackDuration(shownMs),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) => _start(d.localPosition.dx, width),
                onHorizontalDragUpdate: (d) =>
                    _update(d.localPosition.dx, width),
                onHorizontalDragEnd: (_) => _end(),
                onHorizontalDragCancel: () => setState(() => _drag = null),
                onTapDown: (d) => _start(d.localPosition.dx, width),
                onTapUp: (_) => _end(),
                onTapCancel: () => setState(() => _drag = null),
                child: SizedBox(
                  height: _hitHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      // Track background.
                      Positioned(
                        left: _horizontalPad,
                        right: _horizontalPad,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          height: dragging ? 7 : 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      // Played portion, glowing.
                      Positioned(
                        left: _horizontalPad,
                        width: trackWidth * fraction,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          height: dragging ? 7 : 4,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                              colors: [
                                accent.withValues(alpha: .7),
                                Color.lerp(accent, Colors.white, .3)!,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: .6),
                                blurRadius: dragging ? 14 : 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Thumb.
                      Positioned(
                        left: thumbX - 11,
                        child: AnimatedScale(
                          scale: dragging ? 1.35 : .7,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(color: accent, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: .8),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Floating time bubble while scrubbing.
                      Positioned(
                        left: (thumbX - 32).clamp(0.0, width - 64),
                        bottom: _hitHeight - 2,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: dragging ? 1 : 0,
                            duration: const Duration(milliseconds: 150),
                            child: AnimatedSlide(
                              offset: Offset(0, dragging ? 0 : .3),
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOut,
                              child: Container(
                                width: 64,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accent.withValues(alpha: .5),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  formatTrackDuration(shownMs),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: accent.computeLuminance() > .45
                                        ? Colors.black87
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _horizontalPad),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatTrackDuration(shownMs),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: dragging ? accent : null,
                ),
              ),
              Text(
                // Remaining time while scrubbing, total otherwise.
                dragging
                    ? '-${formatTrackDuration(durationMs - shownMs)}'
                    : formatTrackDuration(durationMs),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
