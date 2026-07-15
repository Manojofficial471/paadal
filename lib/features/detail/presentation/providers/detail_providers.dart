import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/spotify_api_client.dart';
import '../../data/detail_repository.dart';
import '../../domain/album_detail.dart';
import '../../domain/playlist_detail.dart';

final detailRepositoryProvider = Provider<DetailRepository>((ref) {
  final client = ref.watch(spotifyApiClientProvider);
  return DetailRepository(dio: client.dio);
});

final playlistDetailProvider = FutureProvider.autoDispose
    .family<PlaylistDetail, String>((ref, playlistId) {
  return ref.watch(detailRepositoryProvider).getPlaylist(playlistId);
});

final albumDetailProvider =
    FutureProvider.autoDispose.family<AlbumDetail, String>((ref, albumId) {
  return ref.watch(detailRepositoryProvider).getAlbum(albumId);
});
