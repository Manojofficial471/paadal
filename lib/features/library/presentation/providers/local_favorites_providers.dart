import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/track.dart';
import '../../data/local_favorites_store.dart';

final localFavoritesStoreProvider = Provider<LocalFavoritesStore>((ref) {
  return LocalFavoritesStore();
});

/// Keyed by track id. Loads once on first use and stays alive for the
/// app's session (not autoDispose) — favorites should persist across tab
/// switches without a reload flicker.
class LocalFavoritesController extends Notifier<Map<String, Track>> {
  @override
  Map<String, Track> build() {
    _load();
    return const {};
  }

  Future<void> _load() async {
    final store = ref.read(localFavoritesStoreProvider);
    state = await store.load();
  }

  bool isFavorite(String trackId) => state.containsKey(trackId);

  Future<void> toggle(Track track) async {
    final next = Map<String, Track>.from(state);
    if (next.containsKey(track.id)) {
      next.remove(track.id);
    } else {
      next[track.id] = track;
    }
    state = next;
    await ref.read(localFavoritesStoreProvider).save(next);
  }
}

final localFavoritesProvider =
    NotifierProvider<LocalFavoritesController, Map<String, Track>>(
      LocalFavoritesController.new,
    );
