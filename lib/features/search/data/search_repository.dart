import 'package:dio/dio.dart';
import '../../../core/models/album.dart';
import '../../../core/models/artist.dart';
import '../../../core/models/playlist.dart';
import '../../../core/models/track.dart';
import '../domain/search_results.dart';

class SearchRepository {
  SearchRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  // Development-mode Spotify apps (not approved for Extended Quota Mode)
  // are capped at limit=10 per type on /search — anything higher 400s with
  // "Invalid limit", confirmed by probing the live API directly.
  Future<SearchResults> search(String query, {int limit = 10}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/search',
      queryParameters: {
        'q': query,
        'type': 'track,album,artist,playlist',
        'limit': limit,
      },
    );
    final data = response.data ?? const {};

    List<Map<String, dynamic>> itemsOf(String key) {
      final section = data[key] as Map<String, dynamic>?;
      final items = section?['items'] as List<dynamic>?;
      // Spotify's search response can include null entries (e.g. a
      // playlist that was deleted after being indexed) — filter them out.
      return (items ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    }

    return SearchResults(
      tracks: itemsOf('tracks').map(Track.fromJson).toList(growable: false),
      albums: itemsOf('albums').map(Album.fromJson).toList(growable: false),
      artists:
          itemsOf('artists').map(Artist.fromJson).toList(growable: false),
      playlists: itemsOf('playlists')
          .map(Playlist.fromJson)
          .toList(growable: false),
    );
  }
}
