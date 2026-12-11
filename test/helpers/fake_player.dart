import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paadal/features/player/data/notification_audio_handler.dart';
import 'package:paadal/features/player/domain/player_ui_state.dart';
import 'package:paadal/features/player/presentation/providers/player_providers.dart';
import 'package:spotify_sdk/models/album.dart';
import 'package:spotify_sdk/models/artist.dart';
import 'package:spotify_sdk/models/image_uri.dart';
import 'package:spotify_sdk/models/player_options.dart';
import 'package:spotify_sdk/models/player_restrictions.dart';
import 'package:spotify_sdk/models/player_state.dart';
import 'package:spotify_sdk/models/track.dart';

/// A player that's "playing" a fixed track, with no Spotify app involved.
/// Records control calls so tests can assert on them.
class FakePlayerController extends PlayerController {
  FakePlayerController(this._initial);

  final PlayerUiState _initial;
  final calls = <String>[];

  @override
  PlayerUiState build() => _initial;

  /// No Spotify app in tests.
  @override
  Future<void> connect() async {}

  @override
  Future<void> playUri(String spotifyUri) async => calls.add('play:$spotifyUri');
  @override
  Future<void> togglePlayPause() async => calls.add('toggle');
  @override
  Future<void> skipNext() async => calls.add('next');
  @override
  Future<void> skipPrevious() async => calls.add('previous');
  @override
  Future<void> seek(Duration position) async =>
      calls.add('seek:${position.inSeconds}');
  @override
  Future<void> toggleShuffle() async => calls.add('shuffle');
  @override
  Future<void> cycleRepeatMode() async => calls.add('repeat');
}

PlayerUiState playingState({
  String name = 'Enna Nadanthalum (From the Movie With a Long Title)',
  String artist = 'Hiphop Tamizha, Kousalya & A Very Long Featured Artist',
  bool paused = false,
  int durationMs = 214000,
  int positionMs = 64000,
}) {
  final track = Track(
    Album('Album', 'spotify:album:a'),
    Artist(artist, 'spotify:artist:x'),
    [Artist(artist, 'spotify:artist:x')],
    durationMs,
    ImageUri('spotify:image:none'),
    name,
    'spotify:track:t1',
    null,
    isEpisode: false,
    isPodcast: false,
  );
  return PlayerUiState(
    connectionStatus: PlayerConnectionStatus.connected,
    playerState: PlayerState(
      track,
      1.0,
      positionMs,
      PlayerOptions(RepeatMode.off, isShuffling: false),
      PlayerRestrictions(
        canSkipNext: true,
        canSkipPrevious: true,
        canRepeatTrack: true,
        canRepeatContext: true,
        canToggleShuffle: true,
        canSeek: true,
      ),
      isPaused: paused,
    ),
    livePosition: Duration(milliseconds: positionMs),
  );
}

/// Provider overrides for a widget test with [controller] as the player.
List<Override> fakePlayerOverrides(FakePlayerController controller) => [
  paadalAudioHandlerProvider.overrideWithValue(PaadalAudioHandler()),
  playerControllerProvider.overrideWith(() => controller),
];
