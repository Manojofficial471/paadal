import 'package:dio/dio.dart';
import '../../../core/models/track.dart';

class LikedSongsPage {
  const LikedSongsPage({required this.tracks, required this.total});

  final List<Track> tracks;
  final int total;
}

class LibraryRepository {
  LibraryRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<LikedSongsPage> getLikedSongs({
    required int limit,
    required int offset,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me/tracks',
      queryParameters: {'limit': limit, 'offset': offset},
    );
    final data = response.data ?? const {};
    final items = (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((item) => item['track'])
        .whereType<Map<String, dynamic>>()
        .map(Track.fromJson)
        .toList(growable: false);

    return LikedSongsPage(tracks: items, total: data['total'] as int? ?? 0);
  }

  // Deliberately no isTrackSaved/saveTrack/removeTrack here — Spotify
  // returns 403 Forbidden for Save/Remove/Check Saved Tracks on apps in
  // Development Mode (confirmed via direct API testing). Favoriting is
  // handled entirely locally instead; see LocalFavoritesStore.
}
