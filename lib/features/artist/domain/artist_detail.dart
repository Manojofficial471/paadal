import '../../../core/models/album.dart';
import '../../../core/models/artist.dart';
import '../../../core/models/track.dart';

class ArtistDetail {
  const ArtistDetail({
    required this.artist,
    required this.topTracks,
    required this.albums,
  });

  final Artist artist;
  final List<Track> topTracks;
  final List<Album> albums;
}
