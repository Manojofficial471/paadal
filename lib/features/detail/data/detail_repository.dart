import 'package:dio/dio.dart';
import '../../../core/models/album.dart';
import '../../../core/models/playlist.dart';
import '../../../core/models/track.dart';
import '../domain/album_detail.dart';
import '../domain/playlist_detail.dart';

class DetailRepository {
  DetailRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<PlaylistDetail> getPlaylist(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/playlists/$id');
    final data = response.data!;
    final playlist = Playlist.fromJson(data);

    // Spotify's actual response uses `items`/`item` here instead of the
    // publicly documented `tracks`/`track` keys — confirmed directly
    // against the live API. Fall back between both since it's unclear if
    // this is universal or account/playlist-specific.
    final tracksPage =
        (data['tracks'] ?? data['items']) as Map<String, dynamic>;
    final firstItems = (tracksPage['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((entry) => entry['track'] ?? entry['item'])
        .whereType<Map<String, dynamic>>()
        .map(Track.fromJson)
        .toList();

    final rest = await _paginateTracks(
      nextUrl: tracksPage['next'] as String?,
      parseItem: (entry) =>
          (entry['track'] ?? entry['item']) as Map<String, dynamic>?,
    );

    return PlaylistDetail(playlist: playlist, tracks: [...firstItems, ...rest]);
  }

  Future<AlbumDetail> getAlbum(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/albums/$id');
    final data = response.data!;
    final album = Album.fromJson(data);

    final tracksPage = data['tracks'] as Map<String, dynamic>;
    final firstItems = (tracksPage['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Track.fromJson)
        .toList();

    final rest = await _paginateTracks(
      nextUrl: tracksPage['next'] as String?,
      parseItem: (item) => item,
    );

    return AlbumDetail(album: album, tracks: [...firstItems, ...rest]);
  }

  /// Both playlist and album track pages come back with a `next` field
  /// holding the full absolute URL for the following page — follow it
  /// until exhausted so long playlists/albums aren't silently truncated
  /// to the first 50-100 tracks.
  Future<List<Track>> _paginateTracks({
    required String? nextUrl,
    required Map<String, dynamic>? Function(Map<String, dynamic>) parseItem,
  }) async {
    final tracks = <Track>[];
    var url = nextUrl;
    while (url != null) {
      final response = await _dio.get<Map<String, dynamic>>(url);
      final page = response.data!;
      final items = (page['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(parseItem)
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson);
      tracks.addAll(items);
      url = page['next'] as String?;
    }
    return tracks;
  }
}
