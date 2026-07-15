import 'package:dio/dio.dart';
import '../../../core/models/album.dart';
import '../../../core/models/artist.dart';
import '../../../core/models/track.dart';
import '../domain/artist_detail.dart';

class ArtistRepository {
  ArtistRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<ArtistDetail> getArtistDetail(String artistId) async {
    final artistResponse =
        await _dio.get<Map<String, dynamic>>('/artists/$artistId');
    final artist = Artist.fromJson(artistResponse.data!);

    // Top-tracks and albums are fetched independently (not Future.wait)
    // and swallow their own failures — Spotify restricts `top-tracks` for
    // apps not approved for Extended Quota Mode (confirmed via direct
    // testing: 403 Forbidden), and the artist page should still show
    // discography even when that one endpoint is blocked.
    final topTracks = await _getTopTracks(artistId);
    final albums = await _getAlbums(artistId);

    return ArtistDetail(artist: artist, topTracks: topTracks, albums: albums);
  }

  Future<List<Track>> _getTopTracks(String artistId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/artists/$artistId/top-tracks',
        queryParameters: {'market': 'from_token'},
      );
      return ((response.data?['tracks'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<List<Album>> _getAlbums(String artistId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/artists/$artistId/albums',
        queryParameters: {
          'include_groups': 'album,single',
          'limit': 20,
        },
      );
      return ((response.data?['items'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Album.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}
