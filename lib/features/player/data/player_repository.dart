import 'dart:typed_data';
import 'package:spotify_sdk/models/connection_status.dart';
import 'package:spotify_sdk/models/image_uri.dart';
import 'package:spotify_sdk/models/player_state.dart';
import 'package:spotify_sdk/spotify_sdk.dart';
import '../../../core/constants/spotify_constants.dart';

/// Thin wrapper around the [SpotifySdk] static API (App Remote SDK) — keeps
/// the plugin's method-channel calls in one place and out of the
/// presentation layer.
class PlayerRepository {
  Future<bool> connect() {
    return SpotifySdk.connectToSpotifyRemote(
      clientId: SpotifyConstants.clientId,
      redirectUrl: SpotifyConstants.sdkRedirectUri,
      playerName: 'Paadal',
    );
  }

  Future<void> disconnect() => SpotifySdk.disconnect();

  Stream<PlayerState> get playerStateStream => SpotifySdk.subscribePlayerState();

  /// One-off snapshot of what the Spotify app is playing right now. The
  /// subscription above only fires on *changes*, so this is what makes an
  /// already-playing song show up immediately after connecting.
  Future<PlayerState?> getPlayerState() => SpotifySdk.getPlayerState();

  Stream<ConnectionStatus> get connectionStatusStream =>
      SpotifySdk.subscribeConnectionStatus();

  Future<void> play(String spotifyUri) => SpotifySdk.play(spotifyUri: spotifyUri);

  Future<void> queue(String spotifyUri) => SpotifySdk.queue(spotifyUri: spotifyUri);

  Future<void> resume() => SpotifySdk.resume();

  Future<void> pause() => SpotifySdk.pause();

  Future<void> skipNext() => SpotifySdk.skipNext();

  Future<void> skipPrevious() => SpotifySdk.skipPrevious();

  Future<void> seekTo(Duration position) =>
      SpotifySdk.seekTo(positionedMilliseconds: position.inMilliseconds);

  Future<void> setShuffle(bool shuffle) => SpotifySdk.setShuffle(shuffle: shuffle);

  Future<void> toggleRepeat() => SpotifySdk.toggleRepeat();

  Future<Uint8List?> getImage(ImageUri imageUri) {
    return SpotifySdk.getImage(
      imageUri: imageUri,
      dimension: ImageDimension.large,
    );
  }
}
