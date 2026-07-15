import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/track.dart';
import '../../../../core/network/spotify_api_client.dart';
import '../../data/library_repository.dart';

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  final client = ref.watch(spotifyApiClientProvider);
  return LibraryRepository(dio: client.dio);
});

class LibraryPageState {
  const LibraryPageState({
    required this.tracks,
    required this.isLoadingInitial,
    required this.isLoadingMore,
    required this.hasMore,
    required this.error,
  });

  const LibraryPageState.initial()
      : tracks = const [],
        isLoadingInitial = true,
        isLoadingMore = false,
        hasMore = true,
        error = null;

  final List<Track> tracks;
  final bool isLoadingInitial;
  final bool isLoadingMore;
  final bool hasMore;
  final Object? error;
}

/// Infinite-scroll-friendly liked-songs list. Kept as a plain [Notifier]
/// (not [AsyncNotifier]) because loading more is additive — a `loadMore`
/// failure shouldn't wipe out tracks already fetched, which a single
/// AsyncValue.guard around the whole list would do.
class LibraryController extends AutoDisposeNotifier<LibraryPageState> {
  static const _pageSize = 50;

  @override
  LibraryPageState build() {
    Future.microtask(_loadInitial);
    return const LibraryPageState.initial();
  }

  Future<void> _loadInitial() async {
    state = const LibraryPageState.initial();
    try {
      final page = await ref
          .read(libraryRepositoryProvider)
          .getLikedSongs(limit: _pageSize, offset: 0);
      state = LibraryPageState(
        tracks: page.tracks,
        isLoadingInitial: false,
        isLoadingMore: false,
        hasMore: page.tracks.length < page.total,
        error: null,
      );
    } catch (e) {
      state = LibraryPageState(
        tracks: const [],
        isLoadingInitial: false,
        isLoadingMore: false,
        hasMore: false,
        error: e,
      );
    }
  }

  Future<void> refresh() => _loadInitial();

  Future<void> loadMore() async {
    if (state.isLoadingMore || state.isLoadingInitial || !state.hasMore) {
      return;
    }
    state = LibraryPageState(
      tracks: state.tracks,
      isLoadingInitial: false,
      isLoadingMore: true,
      hasMore: state.hasMore,
      error: null,
    );
    try {
      final page = await ref.read(libraryRepositoryProvider).getLikedSongs(
            limit: _pageSize,
            offset: state.tracks.length,
          );
      final merged = [...state.tracks, ...page.tracks];
      state = LibraryPageState(
        tracks: merged,
        isLoadingInitial: false,
        isLoadingMore: false,
        hasMore: merged.length < page.total,
        error: null,
      );
    } catch (_) {
      // Keep what's already loaded; just stop the trailing spinner so the
      // user can retry by scrolling again.
      state = LibraryPageState(
        tracks: state.tracks,
        isLoadingInitial: false,
        isLoadingMore: false,
        hasMore: state.hasMore,
        error: null,
      );
    }
  }
}

final libraryControllerProvider =
    NotifierProvider.autoDispose<LibraryController, LibraryPageState>(
  LibraryController.new,
);

/// Per-track "is this in Liked Songs" check, cached by Riverpod per
/// [trackId] so the same track doesn't get re-queried across screens.
final isTrackSavedProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, trackId) {
  return ref.watch(libraryRepositoryProvider).isTrackSaved(trackId);
});

class LikeController extends Notifier<void> {
  @override
  void build() {}

  Future<void> toggle({
    required String trackId,
    required bool currentlyLiked,
  }) async {
    final repository = ref.read(libraryRepositoryProvider);
    if (currentlyLiked) {
      await repository.removeTrack(trackId);
    } else {
      await repository.saveTrack(trackId);
    }
    ref.invalidate(isTrackSavedProvider(trackId));
    // The Liked Songs list itself needs refreshing too, but only if it's
    // actually been loaded — invalidating is cheap either way.
    ref.invalidate(libraryControllerProvider);
  }
}

final likeControllerProvider = NotifierProvider<LikeController, void>(
  LikeController.new,
);
