import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/spotify_api_client.dart';
import '../../data/search_repository.dart';
import '../../domain/search_results.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  final client = ref.watch(spotifyApiClientProvider);
  return SearchRepository(dio: client.dio);
});

/// Holds the debounced query that actually triggers a network request.
/// The search field updates immediately for a responsive UI; this notifier
/// only commits — and therefore only fires [searchResultsProvider] — after
/// the user pauses typing for 400ms.
class SearchQueryNotifier extends Notifier<String> {
  Timer? _debounce;

  @override
  String build() {
    ref.onDispose(() => _debounce?.cancel());
    return '';
  }

  void onChanged(String rawQuery) {
    _debounce?.cancel();
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      state = '';
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      state = trimmed;
    });
  }

  void clear() {
    _debounce?.cancel();
    state = '';
  }
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

final searchResultsProvider = FutureProvider.autoDispose<SearchResults>((
  ref,
) async {
  final query = ref.watch(searchQueryProvider);
  if (query.isEmpty) return SearchResults.empty;
  final repository = ref.watch(searchRepositoryProvider);
  return repository.search(query);
});
