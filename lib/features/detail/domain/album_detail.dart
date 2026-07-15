import '../../../core/models/album.dart';
import '../../../core/models/track.dart';

class AlbumDetail {
  const AlbumDetail({required this.album, required this.tracks});

  final Album album;
  final List<Track> tracks;

  int get totalDurationMs =>
      tracks.fold(0, (sum, t) => sum + t.durationMs);
}
