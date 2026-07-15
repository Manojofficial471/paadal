import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:spotify_sdk/models/image_uri.dart';
import 'package:spotify_sdk/models/player_state.dart';
import '../../../../core/models/track.dart';
import '../../../../core/network/spotify_api_client.dart';
import '../../../../core/theme/accent_color_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/device_repository.dart';
import '../../data/lyrics_repository.dart';
import '../../data/player_repository.dart';
import '../../data/queue_repository.dart';
import '../../domain/lyrics.dart';
import '../../domain/player_ui_state.dart';
import '../../domain/spotify_device.dart';

final playerRepositoryProvider = Provider<PlayerRepository>((ref) {
  return PlayerRepository();
});

final queueRepositoryProvider = Provider<QueueRepository>((ref) {
  final client = ref.watch(spotifyApiClientProvider);
  return QueueRepository(dio: client.dio);
});

/// Re-fetches whenever the currently playing track's URI changes — the
/// `select` means this doesn't refire on every progress-bar tick, only on
/// an actual track change.
final queueProvider = FutureProvider.autoDispose<List<Track>>((ref) async {
  final currentUri = ref.watch(
    playerControllerProvider.select((s) => s.playerState?.track?.uri),
  );
  if (currentUri == null) return const [];
  return ref.watch(queueRepositoryProvider).getQueue();
});

final lyricsRepositoryProvider = Provider<LyricsRepository>((ref) {
  return LyricsRepository();
});

final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  final client = ref.watch(spotifyApiClientProvider);
  return DeviceRepository(dio: client.dio);
});

final devicesProvider = FutureProvider.autoDispose<List<SpotifyDevice>>((ref) {
  return ref.watch(deviceRepositoryProvider).getDevices();
});

/// Re-fetches whenever the track URI changes (same pattern as
/// [queueProvider]) — selecting on the URI rather than the [Track] object
/// itself avoids refetching on every pause/resume/seek event, since a new
/// Track instance is parsed from each PlayerState update even when it's
/// the same song.
final lyricsProvider = FutureProvider.autoDispose<Lyrics?>((ref) async {
  final uri = ref.watch(
    playerControllerProvider.select((s) => s.playerState?.track?.uri),
  );
  if (uri == null) return null;
  final track = ref.read(playerControllerProvider).playerState!.track!;
  return ref.watch(lyricsRepositoryProvider).getLyrics(
        trackName: track.name,
        artistName: track.artist.name ?? '',
        albumName: track.album.name,
        duration: Duration(milliseconds: track.duration),
      );
});

/// Owns the App Remote connection lifecycle and the live [PlayerUiState].
/// Kept alive for the app's session (not autoDispose) so playback state
/// survives navigating between tabs/screens.
class PlayerController extends Notifier<PlayerUiState> {
  StreamSubscription<PlayerState>? _stateSub;
  Timer? _ticker;
  DateTime _lastEventAt = DateTime.now();
  int _basePositionMs = 0;
  String? _currentArtworkUri;

  @override
  PlayerUiState build() {
    ref.onDispose(() {
      _stateSub?.cancel();
      _ticker?.cancel();
    });
    return const PlayerUiState.initial();
  }

  Future<void> connect() async {
    if (state.connectionStatus == PlayerConnectionStatus.connecting ||
        state.connectionStatus == PlayerConnectionStatus.connected) {
      return;
    }
    state = PlayerUiState(connectionStatus: PlayerConnectionStatus.connecting);
    final repository = ref.read(playerRepositoryProvider);
    try {
      await repository.connect();
      state = const PlayerUiState(
        connectionStatus: PlayerConnectionStatus.connected,
      );
      _stateSub ??= repository.playerStateStream.listen(
        _onPlayerState,
        onError: (_) {},
      );
      _ticker ??= Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _tick(),
      );
    } catch (e) {
      state = PlayerUiState(
        connectionStatus: PlayerConnectionStatus.error,
        connectionError:
            "Couldn't connect to the Spotify app. Make sure it's installed "
            'and you have Premium.',
      );
    }
  }

  /// Ensures a connection, then plays [spotifyUri] (track/album/playlist).
  /// Throws if connecting fails so the caller can surface it (e.g. a
  /// SnackBar) — callers should catch this.
  Future<void> playUri(String spotifyUri) async {
    if (state.connectionStatus != PlayerConnectionStatus.connected) {
      await connect();
    }
    if (state.connectionStatus != PlayerConnectionStatus.connected) {
      throw Exception(state.connectionError ?? "Couldn't connect to Spotify");
    }
    await ref.read(playerRepositoryProvider).play(spotifyUri);
  }

  /// Ensures a connection, then appends [spotifyUri] to the end of the
  /// current queue (doesn't interrupt what's playing). Throws the same way
  /// as [playUri] so callers can surface a failure.
  Future<void> addToQueue(String spotifyUri) async {
    if (state.connectionStatus != PlayerConnectionStatus.connected) {
      await connect();
    }
    if (state.connectionStatus != PlayerConnectionStatus.connected) {
      throw Exception(state.connectionError ?? "Couldn't connect to Spotify");
    }
    await ref.read(playerRepositoryProvider).queue(spotifyUri);
    // Spotify's queue endpoint can lag a beat before reflecting the
    // addition, but this is cheap enough to just refresh eagerly.
    ref.invalidate(queueProvider);
  }

  Future<void> togglePlayPause() async {
    if (!_isUsable) return;
    final repository = ref.read(playerRepositoryProvider);
    if (state.isPaused) {
      await repository.resume();
    } else {
      await repository.pause();
    }
  }

  Future<void> skipNext() async {
    if (!_isUsable) return;
    await ref.read(playerRepositoryProvider).skipNext();
  }

  Future<void> skipPrevious() async {
    if (!_isUsable) return;
    await ref.read(playerRepositoryProvider).skipPrevious();
  }

  Future<void> toggleShuffle() async {
    if (!_isUsable) return;
    final currentlyShuffling =
        state.playerState?.playbackOptions.isShuffling ?? false;
    await ref.read(playerRepositoryProvider).setShuffle(!currentlyShuffling);
  }

  /// The SDK only exposes a cycle-to-next-mode toggle (off → context →
  /// track → off), not "set to X" — so this just advances it and waits for
  /// the next [PlayerState] event to reflect the new mode.
  Future<void> cycleRepeatMode() async {
    if (!_isUsable) return;
    await ref.read(playerRepositoryProvider).toggleRepeat();
  }

  /// Transfers playback to a different Spotify Connect device. This goes
  /// through the Web API (not the App Remote SDK, which has no concept of
  /// other devices), so it works regardless of connection state.
  Future<void> transferPlayback(String deviceId) async {
    await ref.read(deviceRepositoryProvider).transferPlayback(deviceId);
    ref.invalidate(devicesProvider);
  }

  Future<void> seek(Duration position) async {
    if (!_isUsable) return;
    await ref.read(playerRepositoryProvider).seekTo(position);
    // Reflect the seek immediately rather than waiting for the next event.
    _basePositionMs = position.inMilliseconds;
    _lastEventAt = DateTime.now();
    state = PlayerUiState(
      connectionStatus: state.connectionStatus,
      playerState: state.playerState,
      livePosition: position,
      artwork: state.artwork,
    );
  }

  bool get _isUsable =>
      state.connectionStatus == PlayerConnectionStatus.connected &&
      state.hasTrack;

  void _onPlayerState(PlayerState playerState) {
    _basePositionMs = playerState.playbackPosition;
    _lastEventAt = DateTime.now();

    final track = playerState.track;
    final trackChanged = track?.imageUri.raw != _currentArtworkUri;

    state = PlayerUiState(
      connectionStatus: PlayerConnectionStatus.connected,
      playerState: playerState,
      livePosition: Duration(milliseconds: playerState.playbackPosition),
      artwork: trackChanged ? null : state.artwork,
    );

    if (trackChanged) {
      _currentArtworkUri = track?.imageUri.raw;
      if (track != null) {
        _loadArtwork(track.imageUri);
      } else {
        // Nothing playing — fall back to the default Spotify-green accent.
        ref.read(accentColorProvider.notifier).state = AppTheme.defaultAccent;
      }
    }
  }

  Future<void> _loadArtwork(ImageUri imageUri) async {
    try {
      final bytes = await ref.read(playerRepositoryProvider).getImage(imageUri);
      // Discard if the track moved on again while this was in flight.
      if (_currentArtworkUri != imageUri.raw) return;
      state = PlayerUiState(
        connectionStatus: state.connectionStatus,
        playerState: state.playerState,
        livePosition: state.livePosition,
        artwork: bytes,
      );
      if (bytes != null) _updateAccentFrom(bytes, imageUri.raw);
    } catch (_) {
      // Missing artwork isn't worth surfacing as an error state.
    }
  }

  /// Extracts a vibrant swatch from the current album art and pushes it to
  /// [accentColorProvider], which the whole app's [AppTheme] is seeded from
  /// — so the UI's mood shifts with whatever's currently playing.
  Future<void> _updateAccentFrom(Uint8List bytes, String artworkUri) async {
    try {
      final palette = await PaletteGenerator.fromImageProvider(
        MemoryImage(bytes),
        size: const Size(100, 100),
        maximumColorCount: 12,
      );
      // Discard if the track moved on again while this was in flight.
      if (_currentArtworkUri != artworkUri) return;
      final color = palette.vibrantColor?.color ??
          palette.dominantColor?.color ??
          palette.mutedColor?.color;
      if (color != null) {
        ref.read(accentColorProvider.notifier).state = color;
      }
    } catch (_) {
      // Keep whatever accent was already showing.
    }
  }

  void _tick() {
    final playerState = state.playerState;
    if (playerState == null ||
        playerState.isPaused ||
        state.connectionStatus != PlayerConnectionStatus.connected) {
      return;
    }
    final elapsedMs =
        (DateTime.now().difference(_lastEventAt).inMilliseconds *
                playerState.playbackSpeed)
            .round();
    final durationMs = playerState.track?.duration ?? 0;
    final newPositionMs =
        (_basePositionMs + elapsedMs).clamp(0, durationMs);
    state = PlayerUiState(
      connectionStatus: state.connectionStatus,
      playerState: playerState,
      livePosition: Duration(milliseconds: newPositionMs),
      artwork: state.artwork,
    );
  }
}

final playerControllerProvider =
    NotifierProvider<PlayerController, PlayerUiState>(PlayerController.new);
