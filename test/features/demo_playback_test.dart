import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paadal/features/player/data/demo_player_repository.dart';
import 'package:paadal/features/player/data/notification_audio_handler.dart';
import 'package:paadal/features/player/presentation/providers/demo_playback_provider.dart';
import 'package:paadal/features/player/presentation/providers/player_providers.dart';
import 'package:spotify_sdk/models/player_options.dart';
import 'package:spotify_sdk/models/player_state.dart';

void main() {
  group('DemoPlayerRepository', () {
    late DemoPlayerRepository repo;
    late List<PlayerState> events;

    setUp(() async {
      repo = DemoPlayerRepository();
      events = [];
      repo.playerStateStream.listen(events.add);
      await repo.connect();
    });
    tearDown(() => repo.disconnect());

    Future<PlayerState> now() async => (await repo.getPlayerState())!;

    test('connect starts a demo track playing', () async {
      final s = await now();
      expect(s.track!.name, 'Midnight Monsoon');
      expect(s.isPaused, isFalse);
    });

    test('pause / resume', () async {
      await repo.pause();
      expect((await now()).isPaused, isTrue);
      await repo.resume();
      expect((await now()).isPaused, isFalse);
      expect(
        events.length,
        greaterThanOrEqualTo(2),
        reason: 'every control broadcasts a state, like the real SDK',
      );
    });

    test('seek moves the position', () async {
      await repo.pause();
      await repo.seekTo(const Duration(seconds: 90));
      expect((await now()).playbackPosition, 90000);
    });

    test('skip next / previous', () async {
      await repo.skipNext();
      expect((await now()).track!.name, 'Neon Kolam');
      await repo.skipPrevious(); // near the start → previous track
      expect((await now()).track!.name, 'Midnight Monsoon');
      await repo.seekTo(const Duration(seconds: 30));
      await repo.skipPrevious(); // >3s in → restart same track
      final s = await now();
      expect(s.track!.name, 'Midnight Monsoon');
      expect(s.playbackPosition, lessThan(1000));
    });

    test('shuffle and repeat cycle like the SDK', () async {
      await repo.setShuffle(true);
      expect((await now()).playbackOptions.isShuffling, isTrue);
      await repo.toggleRepeat();
      expect((await now()).playbackOptions.repeatMode, RepeatMode.context);
      await repo.toggleRepeat();
      expect((await now()).playbackOptions.repeatMode, RepeatMode.track);
      await repo.toggleRepeat();
      expect((await now()).playbackOptions.repeatMode, RepeatMode.off);
    });

    testWidgets('advances to the next track when one ends', (tester) async {
      final r = DemoPlayerRepository();
      await r.connect();
      await r.seekTo(const Duration(seconds: 213)); // 1s before the end
      await tester.pump(const Duration(seconds: 2));
      expect((await r.getPlayerState())!.track!.name, 'Neon Kolam');
      await r.disconnect();
    });
  });

  testWidgets('demo mode drives the real player controller', (tester) async {
    final container = ProviderContainer(
      overrides: [
        paadalAudioHandlerProvider.overrideWithValue(PaadalAudioHandler()),
        demoPlaybackProvider.overrideWith(_AlwaysOn.new),
      ],
    );
    final controller = container.read(playerControllerProvider.notifier);
    await controller.connect();
    await tester.pump();
    final state = container.read(playerControllerProvider);
    expect(state.playerState?.track?.name, 'Midnight Monsoon');

    await controller.skipNext();
    await tester.pump();
    expect(
      container.read(playerControllerProvider).playerState?.track?.name,
      'Neon Kolam',
    );

    await container.read(playerRepositoryProvider).disconnect();
    container.dispose();
    await tester.pump();
  });
}

class _AlwaysOn extends DemoPlaybackController {
  @override
  bool build() => true;
}
