import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/artist.dart';
import '../../../../core/models/playlist.dart';
import '../../../../core/models/track.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/network/spotify_api_client.dart';
import '../../data/home_repository.dart';

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  final client = ref.watch(spotifyApiClientProvider);
  return HomeRepository(dio: client.dio);
});

// Kept as independent providers (rather than one combined future) so each
// section can load, error, and retry on its own — a slow/failing "Top
// Artists" call shouldn't block Recently Played from rendering.
final recentlyPlayedProvider = FutureProvider.autoDispose<List<Track>>((ref) {
  return ref.watch(homeRepositoryProvider).getRecentlyPlayed();
});

final topArtistsProvider = FutureProvider.autoDispose<List<Artist>>((ref) {
  return ref.watch(homeRepositoryProvider).getTopArtists();
});

final topTracksProvider = FutureProvider.autoDispose<List<Track>>((ref) {
  return ref.watch(homeRepositoryProvider).getTopTracks();
});

final yourPlaylistsProvider = FutureProvider.autoDispose<List<Playlist>>((ref) {
  return ref.watch(homeRepositoryProvider).getYourPlaylists();
});

final userProfileProvider = FutureProvider.autoDispose<UserProfile>((ref) {
  return ref.watch(homeRepositoryProvider).getCurrentUserProfile();
});

String greetingForNow() {
  final hour = DateTime.now().hour;
  if (hour < 5) return 'Good night';
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}
