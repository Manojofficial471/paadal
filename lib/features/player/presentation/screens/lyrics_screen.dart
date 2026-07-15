import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../../domain/lyrics.dart';
import '../providers/player_providers.dart';

class LyricsScreen extends ConsumerStatefulWidget {
  const LyricsScreen({super.key});

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  final _scrollController = ScrollController();
  int _lastAutoScrolledIndex = -1;

  static const _lineHeight = 46.0;
  static const _topPadding = 220.0;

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

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Lyrics'),
        backgroundColor: Colors.transparent,
      ),
      body: lyricsAsync.when(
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
            return _SyncedLyricsView(
              lines: lyrics.syncedLines!,
              position: position,
              scrollController: _scrollController,
              onAutoScroll: _autoScrollTo,
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Text(
              lyrics.plainText ?? '',
              style: const TextStyle(fontSize: 17, height: 1.7),
            ),
          );
        },
      ),
    );
  }

  void _autoScrollTo(int index) {
    if (index == _lastAutoScrolledIndex || !_scrollController.hasClients) {
      return;
    }
    _lastAutoScrolledIndex = index;
    final target = (index * _lineHeight - 120)
        .clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }
}

class _SyncedLyricsView extends StatelessWidget {
  const _SyncedLyricsView({
    required this.lines,
    required this.position,
    required this.scrollController,
    required this.onAutoScroll,
  });

  final List<LyricLine> lines;
  final Duration position;
  final ScrollController scrollController;
  final ValueChanged<int> onAutoScroll;

  @override
  Widget build(BuildContext context) {
    var currentIndex = 0;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].timestamp <= position) currentIndex = i;
    }
    WidgetsBinding.instance
        .addPostFrameCallback((_) => onAutoScroll(currentIndex));

    final accent = Theme.of(context).colorScheme.primary;

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(
        vertical: _LyricsScreenState._topPadding,
        horizontal: 24,
      ),
      itemCount: lines.length,
      itemBuilder: (context, index) {
        final active = index == currentIndex;
        final text = lines[index].text;
        return AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 250),
          style: TextStyle(
            fontSize: active ? 22 : 17,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active ? accent : Colors.white.withValues(alpha: .45),
            height: 1.5,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(text.isEmpty ? '♪' : text),
          ),
        );
      },
    );
  }
}
