import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../../domain/lyrics.dart';
import '../providers/player_providers.dart';

/// Synced (or plain-text) lyrics that auto-scroll in step with playback.
/// Shared by the full-screen [LyricsScreen] and the landscape "song mode"
/// panel on [NowPlayingScreen] — kept in one place so both stay in sync
/// with lrclib.net response handling.
class LyricsPanel extends ConsumerStatefulWidget {
  const LyricsPanel({
    super.key,
    this.padding = const EdgeInsets.symmetric(horizontal: 24),
    this.topPadding = 220,
    this.bottomPadding = 220,
    this.activeFontSize = 22,
    this.inactiveFontSize = 17,
    this.alignment = TextAlign.left,
    this.showSyncButton = false,
  });

  final EdgeInsets padding;
  final double topPadding;
  final double bottomPadding;
  final double activeFontSize;
  final double inactiveFontSize;
  final TextAlign alignment;

  /// Shows a manual "re-center" button over the panel. The landscape
  /// song-mode panel is the tight one where a missed auto-scroll (an
  /// inactive-line rebuild racing the scroll animation, or a jump landing
  /// just outside the ListView's cache extent) is most visible — the active
  /// line can end up scrolled out of view entirely with no further position
  /// updates to nudge it back. The full-screen page has enough room that
  /// this rarely matters, so it's opt-in rather than always-on.
  final bool showSyncButton;

  @override
  ConsumerState<LyricsPanel> createState() => _LyricsPanelState();
}

class _LyricsPanelState extends ConsumerState<LyricsPanel> {
  final _scrollController = ScrollController();
  int _lastAutoScrolledIndex = -1;
  List<LyricLine>? _lastLines;

  // Every row is forced to this exact height (see [_SyncedLyrics]'s
  // itemExtent and single-line text) so `index * _lineHeight` below is the
  // real on-screen offset, not an estimate — a previous version tried to
  // center using an *average* line height while letting text wrap, which
  // drifted further off with every line the song passed (worse in the
  // narrower landscape column, where more lines wrapped) until the active
  // line scrolled out of the panel entirely.
  static const _lineHeight = 48.0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lyricsAsync = ref.watch(lyricsProvider);
    final position =
        ref.watch(playerControllerProvider.select((s) => s.livePosition));

    return lyricsAsync.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      error: (error, stackTrace) => const ErrorState(
        message: "Couldn't load lyrics right now.",
      ),
      data: (lyrics) {
        if (lyrics == null || !lyrics.hasContent) {
          return const EmptyState(
            icon: Icons.lyrics_outlined,
            message: 'No lyrics found for this song.\n(lrclib.net is '
                "community-sourced — coverage isn't complete.)",
          );
        }

        if (lyrics.isSynced) {
          final lines = lyrics.syncedLines!;
          if (!identical(_lastLines, lines)) {
            // A new song's lyrics — start the auto-scroll fresh instead of
            // comparing against an index from the previous track.
            _lastLines = lines;
            _lastAutoScrolledIndex = -1;
          }
          final syncedLyrics = _SyncedLyrics(
            lines: lines,
            position: position,
            scrollController: _scrollController,
            onAutoScroll: _autoScrollTo,
            lineHeight: _lineHeight,
            padding: widget.padding,
            topPadding: widget.topPadding,
            bottomPadding: widget.bottomPadding,
            activeFontSize: widget.activeFontSize,
            inactiveFontSize: widget.inactiveFontSize,
            alignment: widget.alignment,
          );
          if (!widget.showSyncButton) return syncedLyrics;
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              syncedLyrics,
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Material(
                  color: Colors.black.withValues(alpha: .55),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Re-sync lyrics',
                    iconSize: 18,
                    color: Colors.white,
                    icon: const Icon(Icons.sync_rounded),
                    onPressed: _manualResync,
                  ),
                ),
              ),
            ],
          );
        }

        return SingleChildScrollView(
          padding: widget.padding.add(const EdgeInsets.symmetric(vertical: 24)),
          child: Text(
            lyrics.plainText ?? '',
            textAlign: widget.alignment,
            style: TextStyle(fontSize: widget.inactiveFontSize, height: 1.7),
          ),
        );
      },
    );
  }

  void _autoScrollTo(int index) {
    if (index == _lastAutoScrolledIndex || !_scrollController.hasClients) {
      return;
    }
    _lastAutoScrolledIndex = index;
    final position = _scrollController.position;
    final itemTop = widget.topPadding + index * _lineHeight;
    final target = (itemTop - position.viewportDimension / 2 + _lineHeight / 2)
        .clamp(0.0, position.maxScrollExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  /// Forces the next tick to re-center on the active line even if its
  /// index hasn't changed — the manual fallback for when auto-scroll missed
  /// (line scrolled out of view with nothing left to trigger a retry).
  void _manualResync() {
    setState(() => _lastAutoScrolledIndex = -1);
  }
}

class _SyncedLyrics extends StatelessWidget {
  const _SyncedLyrics({
    required this.lines,
    required this.position,
    required this.scrollController,
    required this.onAutoScroll,
    required this.lineHeight,
    required this.padding,
    required this.topPadding,
    required this.bottomPadding,
    required this.activeFontSize,
    required this.inactiveFontSize,
    required this.alignment,
  });

  final List<LyricLine> lines;
  final Duration position;
  final ScrollController scrollController;
  final ValueChanged<int> onAutoScroll;
  final double lineHeight;
  final EdgeInsets padding;
  final double topPadding;
  final double bottomPadding;
  final double activeFontSize;
  final double inactiveFontSize;
  final TextAlign alignment;

  @override
  Widget build(BuildContext context) {
    var currentIndex = 0;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].timestamp <= position) currentIndex = i;
    }
    WidgetsBinding.instance
        .addPostFrameCallback((_) => onAutoScroll(currentIndex));

    final accent = Theme.of(context).colorScheme.primary;

    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
        stops: [0.0, 0.06, 0.94, 1.0],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: ListView.builder(
        controller: scrollController,
        // A fixed per-row height keeps the auto-scroll math in
        // [_LyricsPanelState._autoScrollTo] exact — see its comment. That
        // means each row is capped to one line (below), trading wrapping
        // for a highlight that reliably stays centered.
        itemExtent: lineHeight,
        padding: EdgeInsets.only(
          left: padding.left,
          right: padding.right,
          top: topPadding,
          bottom: bottomPadding,
        ),
        itemCount: lines.length,
        itemBuilder: (context, index) {
          final active = index == currentIndex;
          final text = lines[index].text;
          return Align(
            alignment: alignment == TextAlign.right
                ? Alignment.centerRight
                : alignment == TextAlign.center
                    ? Alignment.center
                    : Alignment.centerLeft,
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: active ? activeFontSize : inactiveFontSize,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                color: active ? accent : Colors.white.withValues(alpha: .45),
              ),
              child: Text(
                text.isEmpty ? '♪' : text,
                textAlign: alignment,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
    );
  }
}
