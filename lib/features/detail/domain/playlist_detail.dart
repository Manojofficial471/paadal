import '../../../core/models/playlist.dart';
import '../../../core/models/track.dart';

class PlaylistDetail {
  const PlaylistDetail({required this.playlist, required this.tracks});

  final Playlist playlist;
  final List<Track> tracks;

  int get totalDurationMs =>
      tracks.fold(0, (sum, t) => sum + t.durationMs);
}
