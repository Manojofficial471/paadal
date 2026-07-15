class SpotifyImage {
  const SpotifyImage({this.url, this.width, this.height});

  final String? url;
  final int? width;
  final int? height;

  factory SpotifyImage.fromJson(Map<String, dynamic> json) {
    return SpotifyImage(
      url: json['url'] as String?,
      width: json['width'] as int?,
      height: json['height'] as int?,
    );
  }

  /// Picks the best-fit image URL from a Spotify `images` array (largest
  /// first, as the API returns them), or null if the array is empty.
  static String? bestUrl(List<dynamic>? images) {
    if (images == null || images.isEmpty) return null;
    return (images.first as Map<String, dynamic>)['url'] as String?;
  }
}
