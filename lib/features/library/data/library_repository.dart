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

  Future<bool> isTrackSaved(String trackId) async {
    final response = await _dio.get<List<dynamic>>(
      '/me/tracks/contains',
      queryParameters: {'ids': trackId},
    );
    final results = response.data ?? const [];
    return results.isNotEmpty && results.first == true;
  }

  Future<void> saveTrack(String trackId) {
    return _dio.put('/me/tracks', queryParameters: {'ids': trackId});
  }

  Future<void> removeTrack(String trackId) {
    return _dio.delete('/me/tracks', queryParameters: {'ids': trackId});
  }
}
