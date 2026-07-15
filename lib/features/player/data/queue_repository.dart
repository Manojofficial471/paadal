import 'package:dio/dio.dart';
import '../../../core/models/track.dart';

/// Wraps Spotify's `/me/player/queue` Web API endpoint — reflects the
/// actual Spotify Connect queue, which the App Remote-controlled playback
/// participates in as a device. There's no equivalent in the App Remote
/// SDK itself, so this goes through the authenticated Web API client
/// instead of [PlayerRepository].
class QueueRepository {
  QueueRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  /// Returns the upcoming queue (does not include the currently playing
  /// track), or an empty list if there's nothing queued or the request
  /// fails — this is a nice-to-have, not worth surfacing as an error state.
  Future<List<Track>> getQueue() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/me/player/queue');
      final queue = (response.data?['queue'] as List<dynamic>?) ?? const [];
      return queue
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}
