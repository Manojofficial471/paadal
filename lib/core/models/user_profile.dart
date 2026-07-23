import 'spotify_image.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    this.email,
    this.imageUrl,
    this.product,
  });

  final String id;
  final String displayName;
  final String? email;
  final String? imageUrl;

  /// "premium", "free", or "open" — Spotify's own product tier values.
  final String? product;

  bool get isPremium => product == 'premium';

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? 'Spotify User',
      email: json['email'] as String?,
      imageUrl: SpotifyImage.bestUrl(json['images'] as List<dynamic>?),
      product: json['product'] as String?,
    );
  }
}
