class SpotifyDevice {
  const SpotifyDevice({
    required this.id,
    required this.name,
    required this.type,
    required this.isActive,
    required this.volumePercent,
  });

  final String? id;
  final String name;
  final String type;
  final bool isActive;
  final int? volumePercent;

  factory SpotifyDevice.fromJson(Map<String, dynamic> json) {
    return SpotifyDevice(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'Unknown device',
      type: json['type'] as String? ?? 'Computer',
      isActive: json['is_active'] as bool? ?? false,
      volumePercent: json['volume_percent'] as int?,
    );
  }
}
