import 'package:dio/dio.dart';
import '../../../core/models/artist.dart';
import '../../../core/models/playlist.dart';
import '../../../core/models/track.dart';
import '../../../core/models/user_profile.dart';

class HomeRepository {
  HomeRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<UserProfile> getCurrentUserProfile() async {
    final response = await _dio.get<Map<String, dynamic>>('/me');
    return UserProfile.fromJson(response.data!);
  }

  Future<List<Track>> getTopTracks({int limit = 10}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me/top/tracks',
      queryParameters: {'limit': limit, 'time_range': 'medium_term'},
    );
    final items = (response.data?['items'] as List<dynamic>?) ?? const [];
    return items
        .cast<Map<String, dynamic>>()
        .map(Track.fromJson)
        .toList(growable: false);
  }

  Future<List<Track>> getRecentlyPlayed({int limit = 20}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me/player/recently-played',
      queryParameters: {'limit': limit},
    );
    final items = (response.data?['items'] as List<dynamic>?) ?? const [];
    // Recently-played history can repeat the same track across sessions —
    // de-dupe by track id so the row doesn't show visual duplicates.
    final seen = <String>{};
    final tracks = <Track>[];
    for (final item in items.cast<Map<String, dynamic>>()) {
      final track = Track.fromJson(item['track'] as Map<String, dynamic>);
      if (seen.add(track.id)) tracks.add(track);
    }
    return tracks;
  }

  Future<List<Artist>> getTopArtists({int limit = 10}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me/top/artists',
      queryParameters: {'limit': limit, 'time_range': 'medium_term'},
    );
    final items = (response.data?['items'] as List<dynamic>?) ?? const [];
    return items
        .cast<Map<String, dynamic>>()
        .map(Artist.fromJson)
        .toList(growable: false);
  }

  /// Spotify deprecated `/browse/featured-playlists` for apps created after
  /// 2024-11-27, so this surfaces the user's own playlists instead — same
  /// visual slot on Home, a call that's guaranteed to keep working.
  Future<List<Playlist>> getYourPlaylists({int limit = 20}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me/playlists',
      queryParameters: {'limit': limit},
    );
    final items = (response.data?['items'] as List<dynamic>?) ?? const [];
    return items
        .cast<Map<String, dynamic>>()
        .map(Playlist.fromJson)
        .toList(growable: false);
  }
}
