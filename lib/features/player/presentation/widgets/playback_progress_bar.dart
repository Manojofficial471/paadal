import 'package:flutter/material.dart';
import '../../../../core/utils/duration_formatter.dart';

/// Slider-based progress bar. While the user is dragging, the displayed
/// position tracks the drag instead of the live playback position — it
/// only calls [onSeekEnd] once they release.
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
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final durationMs = widget.duration.inMilliseconds;
    final maxMs = durationMs > 0 ? durationMs.toDouble() : 1.0;
    final currentValue =
        _dragValue ?? widget.position.inMilliseconds.clamp(0, maxMs).toDouble();
    final displayPosition = _dragValue != null
        ? Duration(milliseconds: _dragValue!.round())
        : widget.position;

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: Slider(
            value: currentValue.clamp(0, maxMs),
            max: maxMs,
            onChanged: durationMs > 0
                ? (value) => setState(() => _dragValue = value)
                : null,
            onChangeEnd: durationMs > 0
                ? (value) {
                    widget.onSeekEnd(Duration(milliseconds: value.round()));
                    setState(() => _dragValue = null);
                  }
                : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatTrackDuration(displayPosition.inMilliseconds),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                formatTrackDuration(widget.duration.inMilliseconds),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
