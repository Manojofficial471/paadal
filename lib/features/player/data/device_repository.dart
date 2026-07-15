import 'package:dio/dio.dart';
import '../domain/spotify_device.dart';

/// Spotify Connect device management — separate from the App Remote SDK
/// entirely, since device listing/transfer is Web API-only.
class DeviceRepository {
  DeviceRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<List<SpotifyDevice>> getDevices() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/me/player/devices');
    final devices = (response.data?['devices'] as List<dynamic>?) ?? const [];
    return devices
        .whereType<Map<String, dynamic>>()
        .map(SpotifyDevice.fromJson)
        .toList(growable: false);
  }

  Future<void> transferPlayback(String deviceId) {
    return _dio.put<void>(
      '/me/player',
      data: {
        'device_ids': [deviceId],
        'play': true,
      },
    );
  }
}
