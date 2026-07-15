import 'spotify_image.dart';

class Artist {
  const Artist({
    required this.id,
    required this.name,
    this.imageUrl,
    this.genres = const [],
    this.followers,
  });

  final String id;
  final String name;
  final String? imageUrl;
  final List<String> genres;
  final int? followers;

  factory Artist.fromJson(Map<String, dynamic> json) {
    final followersObj = json['followers'] as Map<String, dynamic>?;
    return Artist(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unknown artist',
      imageUrl: SpotifyImage.bestUrl(json['images'] as List<dynamic>?),
      genres: (json['genres'] as List<dynamic>?)?.cast<String>() ?? const [],
      followers: followersObj?['total'] as int?,
    );
  }
}
