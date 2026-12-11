import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paadal/features/player/data/notification_audio_handler.dart';
import 'package:paadal/features/player/data/player_repository.dart';
import 'package:paadal/features/player/domain/player_ui_state.dart';
import 'package:paadal/features/player/presentation/providers/player_providers.dart';
import 'package:spotify_sdk/models/connection_status.dart';
import 'package:spotify_sdk/models/image_uri.dart';
import 'package:spotify_sdk/models/player_state.dart';
import '../helpers/fake_player.dart';

/// Stands in for the Spotify App Remote: a song is "already playing", and
/// the change stream stays silent unless a test pushes an event.
class FakeRepository extends PlayerRepository {
  FakeRepository(this.nowPlaying);

  PlayerState? nowPlaying;
  int connects = 0;
  int snapshots = 0;
  final states = StreamController<PlayerState>.broadcast();
  final connection = StreamController<ConnectionStatus>.broadcast();

  @override
  Future<bool> connect() async {
    connects++;
    return true;
  }

  @override
  Stream<PlayerState> get playerStateStream => states.stream;

  @override
  Stream<ConnectionStatus> get connectionStatusStream => connection.stream;

  @override
  Future<PlayerState?> getPlayerState() async {
    snapshots++;
    return nowPlaying;
  }

  @override
  Future<Uint8List?> getImage(ImageUri imageUri) async => null;
}

void main() {
  late FakeRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = FakeRepository(playingState().playerState);
    container = ProviderContainer(
      overrides: [
        paadalAudioHandlerProvider.overrideWithValue(PaadalAudioHandler()),
        playerRepositoryProvider.overrideWithValue(repo),
      ],
    );
  });
  // Disposed at the end of each test body (see [done]): the controller's
  // position ticker is a periodic Timer, and testWidgets fails if one is
  // still pending when the body returns.
  Future<void> done(WidgetTester tester) async {
    container.dispose();
    await tester.pump();
  }

  PlayerUiState read() => container.read(playerControllerProvider);
  PlayerController controller() =>
      container.read(playerControllerProvider.notifier);

  testWidgets('a song already playing shows right after connecting', (
    tester,
  ) async {
    await controller().connect();
    expect(read().connectionStatus, PlayerConnectionStatus.connected);
    expect(
      read().playerState?.track?.name,
      contains('Enna Nadanthalum'),
      reason: 'no change event was sent — this must come from the snapshot',
    );
    expect(read().livePosition, const Duration(seconds: 64));
    await done(tester);
  });

  testWidgets('a dropped connection goes idle but keeps the last song', (
    tester,
  ) async {
    await controller().connect();
    repo.connection.add(ConnectionStatus('lost', null, null, connected: false));
    await tester.pump();
    expect(read().connectionStatus, PlayerConnectionStatus.idle);
    expect(read().hasTrack, isTrue, reason: 'no empty flash on disconnect');
    await done(tester);
  });

  testWidgets('returning to the app reconnects after a drop', (tester) async {
    await controller().connect();
    repo.connection.add(ConnectionStatus('lost', null, null, connected: false));
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(repo.connects, 2);
    expect(read().connectionStatus, PlayerConnectionStatus.connected);
    await done(tester);
  });

  testWidgets('returning to the app while connected refreshes the song', (
    tester,
  ) async {
    await controller().connect();
    final before = repo.snapshots;
    repo.nowPlaying = playingState(name: 'Kaathellam').playerState;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(repo.snapshots, before + 1);
    expect(repo.connects, 1, reason: 'no needless reconnect');
    expect(read().playerState?.track?.name, 'Kaathellam');
    await done(tester);
  });
}
