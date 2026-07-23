import 'package:dio/dio.dart';
import '../../../core/models/album.dart';
import '../../../core/models/artist.dart';
import '../domain/artist_detail.dart';

class ArtistRepository {
  ArtistRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  // Deliberately no top-tracks call here — Spotify restricts
  // `/artists/{id}/top-tracks` to apps approved for Extended Quota Mode
  // (confirmed via direct testing: 403 Forbidden), so it's a dead endpoint
  // for this app and not worth the wasted request.
  Future<ArtistDetail> getArtistDetail(String artistId) async {
    final artistResponse =
        await _dio.get<Map<String, dynamic>>('/artists/$artistId');
    final artist = Artist.fromJson(artistResponse.data!);
    final albums = await _getAlbums(artistId);

    return ArtistDetail(artist: artist, albums: albums);
  }

  Future<List<Album>> _getAlbums(String artistId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/artists/$artistId/albums',
        queryParameters: {
          'include_groups': 'album,single',
          'market': 'from_token',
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
