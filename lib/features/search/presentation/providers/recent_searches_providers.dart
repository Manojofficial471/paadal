import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/track.dart';
import '../../data/recent_searches_store.dart';

final recentSearchesStoreProvider = Provider<RecentSearchesStore>((ref) {
  return RecentSearchesStore();
});

/// Not autoDispose — should persist across tab switches without a reload
/// flicker, same reasoning as [LocalFavoritesController].
class RecentSearchesController extends Notifier<List<Track>> {
  // Mutators must wait on this before touching [state] — otherwise a
  // late-resolving _load() can stomp an add()/remove() that raced ahead
  // of it and silently revert to the stale persisted list.
  late Future<void> _ready;

  @override
  List<Track> build() {
    _ready = _load();
    return const [];
  }

  Future<void> _load() async {
    final store = ref.read(recentSearchesStoreProvider);
    state = await store.load();
  }

  Future<void> add(Track track) async {
    await _ready;
    final next = [track, ...state.where((t) => t.id != track.id)];
    state = next;
    await ref.read(recentSearchesStoreProvider).save(next);
  }

  Future<void> remove(String trackId) async {
    await _ready;
    final next = state.where((t) => t.id != trackId).toList();
    state = next;
    await ref.read(recentSearchesStoreProvider).save(next);
  }

  Future<void> clear() async {
    await _ready;
    state = const [];
    await ref.read(recentSearchesStoreProvider).save(const []);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesController, List<Track>>(
      RecentSearchesController.new,
    );
