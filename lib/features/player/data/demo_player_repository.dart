import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:spotify_sdk/models/album.dart';
import 'package:spotify_sdk/models/artist.dart';
import 'package:spotify_sdk/models/connection_status.dart';
import 'package:spotify_sdk/models/image_uri.dart';
import 'package:spotify_sdk/models/player_options.dart';
import 'package:spotify_sdk/models/player_restrictions.dart';
import 'package:spotify_sdk/models/player_state.dart';
import 'package:spotify_sdk/models/track.dart';
import 'player_repository.dart';

/// Development stand-in for the Spotify App Remote, for the iOS Simulator
/// (which can't run the Spotify app). Plays a few demo tracks on a
/// simulated clock — no audio — and answers every control (play/pause,
/// skip, seek, shuffle, repeat) the way the real SDK does, by emitting
/// [PlayerState]s. PlayerController can't tell the difference, so the mini
/// player, Now Playing screen, notification and widget all run their real
/// code paths. Only offered in debug builds (see `demoPlaybackProvider`).
class DemoPlayerRepository extends PlayerRepository {
  DemoPlayerRepository();

  static const _tracks = [
    (
      name: 'Midnight Monsoon',
      artist: 'Paadal Demo Band',
      album: 'Rain Sessions',
      seconds: 214,
      art: 'https://picsum.photos/seed/paadal-monsoon/640',
    ),
    (
      name: 'Neon Kolam',
      artist: 'Studio Test Orchestra',
      album: 'City Lights',
      seconds: 187,
      art: 'https://picsum.photos/seed/paadal-neon/640',
    ),
    (
      name: 'Coastal Drive (Extended Mix With A Long Title)',
      artist: 'The Placeholder Collective feat. Sample Singer',
      album: 'Long Roads',
      seconds: 263,
      art: 'https://picsum.photos/seed/paadal-coast/640',
    ),
    (
      name: 'Sunrise Raga',
      artist: 'Demo Ensemble',
      album: 'Morning',
      seconds: 156,
      art: 'https://picsum.photos/seed/paadal-sunrise/640',
    ),
  ];

  final _states = StreamController<PlayerState>.broadcast();
  final _connection = StreamController<ConnectionStatus>.broadcast();
  final Map<String, Uint8List> _artCache = {};

  int _index = 0;
  bool _paused = false;
  bool _shuffle = false;
  RepeatMode _repeat = RepeatMode.off;

  /// Position at [_anchor]; while playing, position = this + elapsed.
  int _positionMs = 0;
  DateTime _anchor = DateTime.now();
  Timer? _endTimer;

  int get _durationMs => _tracks[_index].seconds * 1000;

  int get _livePositionMs {
    if (_paused) return _positionMs;
    final elapsed = DateTime.now().difference(_anchor).inMilliseconds;
    return (_positionMs + elapsed).clamp(0, _durationMs);
  }

  PlayerState _snapshot() {
    final t = _tracks[_index];
    final track = Track(
      Album(t.album, 'demo:album:$_index'),
      Artist(t.artist, 'demo:artist:$_index'),
      [Artist(t.artist, 'demo:artist:$_index')],
      _durationMs,
      ImageUri(t.art),
      t.name,
      'demo:track:$_index',
      null,
      isEpisode: false,
      isPodcast: false,
    );
    return PlayerState(
      track,
      1.0,
      _livePositionMs,
      PlayerOptions(_repeat, isShuffling: _shuffle),
      PlayerRestrictions(
        canSkipNext: true,
        canSkipPrevious: true,
        canRepeatTrack: true,
        canRepeatContext: true,
        canToggleShuffle: true,
        canSeek: true,
      ),
      isPaused: _paused,
    );
  }

  /// Freezes the clock at the current position, applies [change], restarts
  /// the clock, reschedules the end-of-track timer and broadcasts.
  void _update(void Function() change) {
    _positionMs = _livePositionMs;
    change();
    _anchor = DateTime.now();
    _endTimer?.cancel();
    if (!_paused) {
      final remaining = _durationMs - _positionMs;
      _endTimer = Timer(Duration(milliseconds: remaining), _onTrackEnd);
    }
    _states.add(_snapshot());
  }

  void _onTrackEnd() {
    _update(() {
      _positionMs = 0;
      if (_repeat == RepeatMode.track) return;
      final last = _index == _tracks.length - 1;
      if (last && _repeat == RepeatMode.off && !_shuffle) {
        _paused = true; // end of the demo queue
      } else {
        _index = _nextIndex();
      }
    });
  }

  int _nextIndex() {
    if (_shuffle) {
      final others = [
        for (var i = 0; i < _tracks.length; i++)
          if (i != _index) i,
      ]..shuffle();
      return others.first;
    }
    return (_index + 1) % _tracks.length;
  }

  // --- PlayerRepository ---------------------------------------------------

  @override
  Future<bool> connect() async {
    _connection.add(ConnectionStatus('demo', null, null, connected: true));
    _update(() {}); // start the clock
    return true;
  }

  @override
  Future<void> disconnect() async {
    _endTimer?.cancel();
  }

  @override
  Stream<PlayerState> get playerStateStream => _states.stream;

  @override
  Stream<ConnectionStatus> get connectionStatusStream => _connection.stream;

  @override
  Future<PlayerState?> getPlayerState() async => _snapshot();

  /// Tapping any song in the app starts the next demo track (there's no
  /// Spotify catalog behind a demo URI).
  @override
  Future<void> play(String spotifyUri) async => _update(() {
    _index = _nextIndex();
    _positionMs = 0;
    _paused = false;
  });

  @override
  Future<void> queue(String spotifyUri) async {}

  @override
  Future<void> resume() async => _update(() => _paused = false);

  @override
  Future<void> pause() async => _update(() => _paused = true);

  @override
  Future<void> skipNext() async => _update(() {
    _index = _nextIndex();
    _positionMs = 0;
  });

  @override
  Future<void> skipPrevious() async => _update(() {
    if (_livePositionMs > 3000) {
      _positionMs = 0;
    } else {
      _index = (_index - 1 + _tracks.length) % _tracks.length;
      _positionMs = 0;
    }
  });

  @override
  Future<void> seekTo(Duration position) async => _update(
    () => _positionMs = position.inMilliseconds.clamp(0, _durationMs),
  );

  @override
  Future<void> setShuffle(bool shuffle) async =>
      _update(() => _shuffle = shuffle);

  /// Same cycle as the real SDK: off → context → track → off.
  @override
  Future<void> toggleRepeat() async => _update(() {
    _repeat = switch (_repeat) {
      RepeatMode.off => RepeatMode.context,
      RepeatMode.context => RepeatMode.track,
      RepeatMode.track => RepeatMode.off,
    };
  });

  /// Downloads (and caches) the demo artwork — the real SDK hands back
  /// bytes from the Spotify app instead.
  @override
  Future<Uint8List?> getImage(ImageUri imageUri) async {
    final url = imageUri.raw;
    final cached = _artCache[url];
    if (cached != null) return cached;
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) return null;
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response) {
        builder.add(chunk);
      }
      return _artCache[url] = builder.takeBytes();
    } catch (_) {
      return null; // offline: the UI falls back to its placeholder
    } finally {
      client.close();
    }
  }
}
