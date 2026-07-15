import 'dart:typed_data';
import 'package:spotify_sdk/models/player_state.dart';

enum PlayerConnectionStatus { idle, connecting, connected, error }

/// UI-facing snapshot of the player: the raw [PlayerState] from spotify_sdk
/// (only updated on play/pause/seek/track-change events) plus a locally
/// interpolated [livePosition] that ticks between those events so the
/// progress bar animates smoothly instead of jumping once a second.
class PlayerUiState {
  const PlayerUiState({
    required this.connectionStatus,
    this.connectionError,
    this.playerState,
    this.livePosition = Duration.zero,
    this.artwork,
  });

  const PlayerUiState.initial()
      : connectionStatus = PlayerConnectionStatus.idle,
        connectionError = null,
        playerState = null,
        livePosition = Duration.zero,
        artwork = null;

  final PlayerConnectionStatus connectionStatus;
  final String? connectionError;
  final PlayerState? playerState;
  final Duration livePosition;
  final Uint8List? artwork;

  bool get hasTrack => playerState?.track != null;
  bool get isPaused => playerState?.isPaused ?? true;
  Duration get trackDuration =>
      Duration(milliseconds: playerState?.track?.duration ?? 0);
}
