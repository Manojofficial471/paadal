import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/spotify_api_client.dart';
import '../../data/artist_repository.dart';
import '../../domain/artist_detail.dart';

final artistRepositoryProvider = Provider<ArtistRepository>((ref) {
  final client = ref.watch(spotifyApiClientProvider);
  return ArtistRepository(dio: client.dio);
});

final artistDetailProvider =
    FutureProvider.autoDispose.family<ArtistDetail, String>((ref, artistId) {
  return ref.watch(artistRepositoryProvider).getArtistDetail(artistId);
});
