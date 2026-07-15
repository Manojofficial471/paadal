import 'spotify_image.dart';

class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.ownerName,
    required this.trackCount,
  });

  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final String ownerName;
  final int trackCount;

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final owner = json['owner'] as Map<String, dynamic>?;
    // Spotify's actual response for a single playlist uses `items` here
    // instead of the publicly documented `tracks` key — observed directly
    // against the live API, not just in docs. Fall back between both.
    final tracks =
        (json['tracks'] ?? json['items']) as Map<String, dynamic>?;
    return Playlist(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Untitled playlist',
      description: json['description'] as String?,
      imageUrl: SpotifyImage.bestUrl(json['images'] as List<dynamic>?),
      ownerName: owner?['display_name'] as String? ?? '',
      trackCount: tracks?['total'] as int? ?? 0,
    );
  }
}
