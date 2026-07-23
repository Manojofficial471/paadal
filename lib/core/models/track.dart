import 'spotify_image.dart';

class Track {
  const Track({
    required this.id,
    required this.name,
    required this.artistNames,
    required this.albumName,
    this.imageUrl,
    required this.durationMs,
    required this.uri,
  });

  final String id;
  final String name;
  final String artistNames;
  final String albumName;
  final String? imageUrl;
  final int durationMs;
  final String uri;

  // Defensive against local files and podcast episodes mixed into
  // playlists — Spotify gives those a null `id` and often omits `artists`
  // entirely, which used to crash the whole playlist load over one track.
  factory Track.fromJson(Map<String, dynamic> json) {
    final album = json['album'] as Map<String, dynamic>?;
    final artists = (json['artists'] as List<dynamic>?) ?? const [];
    final uri = json['uri'] as String? ?? '';
    return Track(
      id: json['id'] as String? ?? uri,
      name: json['name'] as String? ?? 'Unknown track',
      artistNames: artists
          .whereType<Map<String, dynamic>>()
          .map((a) => a['name'] as String?)
          .whereType<String>()
          .join(', '),
      albumName: album?['name'] as String? ?? '',
      imageUrl: SpotifyImage.bestUrl(album?['images'] as List<dynamic>?),
      durationMs: json['duration_ms'] as int? ?? 0,
      uri: uri,
    );
  }

  /// Round-trip serialization for on-device storage (e.g. local
  /// favorites) — deliberately separate from [fromJson], which parses
  /// Spotify's API shape.
  Map<String, dynamic> toLocalJson() => {
        'id': id,
        'name': name,
        'artistNames': artistNames,
        'albumName': albumName,
        'imageUrl': imageUrl,
        'durationMs': durationMs,
        'uri': uri,
      };

  factory Track.fromLocalJson(Map<String, dynamic> json) => Track(
        id: json['id'] as String,
        name: json['name'] as String,
        artistNames: json['artistNames'] as String,
        albumName: json['albumName'] as String,
        imageUrl: json['imageUrl'] as String?,
        durationMs: json['durationMs'] as int,
        uri: json['uri'] as String,
      );
}
