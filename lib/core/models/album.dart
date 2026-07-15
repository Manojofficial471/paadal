import 'spotify_image.dart';

class Album {
  const Album({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.artistNames,
    this.releaseDate,
    this.totalTracks = 0,
  });

  final String id;
  final String name;
  final String? imageUrl;
  final String artistNames;
  final String? releaseDate;
  final int totalTracks;

  factory Album.fromJson(Map<String, dynamic> json) {
    final artists = (json['artists'] as List<dynamic>?) ?? const [];
    return Album(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unknown album',
      imageUrl: SpotifyImage.bestUrl(json['images'] as List<dynamic>?),
      artistNames: artists
          .whereType<Map<String, dynamic>>()
          .map((a) => a['name'] as String?)
          .whereType<String>()
          .join(', '),
      releaseDate: json['release_date'] as String?,
      totalTracks: json['total_tracks'] as int? ?? 0,
    );
  }
}
