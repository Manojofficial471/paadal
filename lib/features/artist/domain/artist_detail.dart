import '../../../core/models/album.dart';
import '../../../core/models/artist.dart';

class ArtistDetail {
  const ArtistDetail({
    required this.artist,
    required this.albums,
  });

  final Artist artist;
  final List<Album> albums;
}
