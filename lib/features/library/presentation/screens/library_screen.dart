import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/network/connectivity_provider.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../../../player/presentation/utils/play_track_action.dart';
import '../../../player/presentation/utils/track_actions_sheet.dart';
import '../../../search/presentation/widgets/search_result_row.dart';
import '../providers/library_providers.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final threshold = _scrollController.position.maxScrollExtent - 400;
    if (_scrollController.position.pixels >= threshold) {
      ref.read(libraryControllerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(libraryControllerProvider);
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;

    return Scaffold(
      appBar: AppBar(title: const Text('Liked Songs')),
      body: Column(
        children: [
          if (!isOnline) const OfflineBanner(),
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  Widget _buildBody(LibraryPageState state) {
    if (state.isLoadingInitial) {
      return ListView.builder(
        itemCount: 10,
        itemBuilder: (context, index) => const SearchResultRowSkeleton(),
      );
    }

    if (state.error != null) {
      return ErrorState(
        message: friendlyErrorMessage(state.error!),
        onRetry: () => ref.read(libraryControllerProvider.notifier).refresh(),
      );
    }

    if (state.tracks.isEmpty) {
      return const EmptyState(
        icon: Icons.favorite_border_rounded,
        message: "Songs you like will show up here.\nTap the heart on any track in Spotify.",
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(libraryControllerProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollController,
        itemCount: state.tracks.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= state.tracks.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          final track = state.tracks[index];
          return SearchResultRow(
            title: track.name,
            subtitle: track.artistNames,
            imageUrl: track.imageUrl,
            onTap: () => playTrackWithFeedback(context, ref, track.uri),
            onLongPress: () => showTrackActionsSheet(
              context,
              ref,
              uri: track.uri,
              title: track.name,
            ),
            favoriteTrack: track,
          ).animate().fadeIn(
                delay: (index.clamp(0, 10) * 20).ms,
                duration: 200.ms,
              );
        },
      ),
    );
  }
}
