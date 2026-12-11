import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paadal/core/models/artist.dart';
import 'package:paadal/core/models/playlist.dart';
import 'package:paadal/core/models/track.dart';
import 'package:paadal/core/models/user_profile.dart';
import 'package:paadal/core/network/connectivity_provider.dart';
import 'package:paadal/features/home/presentation/providers/home_providers.dart';
import 'package:paadal/features/home/presentation/screens/home_screen.dart';
import 'package:paadal/features/library/presentation/providers/library_providers.dart';
import 'package:paadal/features/library/presentation/screens/library_screen.dart';
import 'package:paadal/features/player/domain/player_ui_state.dart';
import 'package:paadal/features/player/presentation/providers/player_providers.dart';
import 'package:paadal/features/player/presentation/screens/now_playing_screen.dart';
import 'package:paadal/features/search/domain/search_results.dart';
import 'package:paadal/features/search/presentation/providers/search_providers.dart';
import 'package:paadal/features/search/presentation/screens/search_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/fake_player.dart';

Track _track(int i) => Track(
  id: 't$i',
  name: 'Song number $i with a fairly long title for truncation',
  artistNames: 'Artist $i, Featured Singer',
  albumName: 'Album',
  durationMs: 200000,
  uri: 'spotify:track:t$i',
);

final _tracks = [for (var i = 0; i < 6; i++) _track(i)];

class _FakeLibrary extends LibraryController {
  @override
  LibraryPageState build() => LibraryPageState(
    tracks: _tracks,
    isLoadingInitial: false,
    isLoadingMore: false,
    hasMore: false,
    error: null,
  );
  @override
  Future<void> loadMore() async {}
}

typedef _Phone = ({String name, Size size, double top, double bottom});
const List<_Phone> _phones = [
  (name: 'iPhone 16e', size: Size(390, 844), top: 47, bottom: 34),
  (name: 'iPhone SE', size: Size(375, 667), top: 20, bottom: 0),
  (name: 'Android 360x780', size: Size(360, 780), top: 24, bottom: 16),
];

Future<void> frames(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WidgetController.hitTestWarningShouldBeFatal = true;
  });
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

  Future<FakePlayerController> pump(
    WidgetTester tester,
    _Phone phone,
    Widget screen,
  ) async {
    tester.view.physicalSize = phone.size * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = FakeViewPadding(
      top: phone.top * 3,
      bottom: phone.bottom * 3,
    );
    tester.view.viewPadding = tester.view.padding;
    addTearDown(tester.view.reset);

    final player = FakePlayerController(const PlayerUiState.initial());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakePlayerOverrides(player),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          recentlyPlayedProvider.overrideWith((ref) async => _tracks),
          topTracksProvider.overrideWith((ref) async => _tracks),
          topArtistsProvider.overrideWith(
            (ref) async => [
              for (var i = 0; i < 5; i++)
                Artist(id: 'a$i', name: 'Artist with a long name $i'),
            ],
          ),
          yourPlaylistsProvider.overrideWith(
            (ref) async => [
              for (var i = 0; i < 4; i++)
                Playlist(
                  id: 'p$i',
                  name: 'Playlist $i',
                  ownerName: 'me',
                  trackCount: 20 + i,
                ),
            ],
          ),
          userProfileProvider.overrideWith(
            (ref) async => const UserProfile(id: 'u', displayName: 'Manoj'),
          ),
          libraryControllerProvider.overrideWith(_FakeLibrary.new),
          searchResultsProvider.overrideWith(
            (ref) async => SearchResults(
              tracks: _tracks,
              albums: const [],
              artists: const [],
              playlists: const [],
            ),
          ),
          queueProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(theme: ThemeData.dark(), home: screen),
      ),
    );
    await frames(tester);
    return player;
  }

  for (final phone in _phones) {
    testWidgets(
      'home: lays out; Jump back in plays and opens the player @ ${phone.name}',
      (tester) async {
        final player = await pump(tester, phone, const HomeScreen());
        expect(find.text('JUMP BACK IN'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel(RegExp('^Jump back in')));
        await frames(tester);
        expect(player.calls, ['play:spotify:track:t0']);
        expect(find.byType(NowPlayingScreen), findsOneWidget);
      },
    );

    testWidgets(
      'home: scrolls through every section without overflow @ ${phone.name}',
      (tester) async {
        await pump(tester, phone, const HomeScreen());
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -1500),
        );
        await frames(tester);
        expect(find.text('Your playlists'), findsOneWidget);
      },
    );

    testWidgets(
      'library: hero card; Play plays the first liked song @ ${phone.name}',
      (tester) async {
        final player = await pump(tester, phone, const LibraryScreen());
        expect(find.text('Liked Songs'), findsOneWidget);
        expect(find.text('6 songs'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Play liked songs'));
        await frames(tester);
        expect(player.calls, ['play:spotify:track:t0']);
        await tester.tap(find.bySemanticsLabel('Shuffle liked songs'));
        await frames(tester);
        expect(player.calls.length, 2);
        expect(player.calls.last, startsWith('play:spotify:track:t'));
      },
    );

    testWidgets('search: glass field and tabs work @ ${phone.name}', (
      tester,
    ) async {
      await pump(tester, phone, const SearchScreen());
      await tester.enterText(find.byType(TextField), 'song');
      await tester.pump(const Duration(milliseconds: 600)); // debounce
      await frames(tester);
      expect(find.textContaining('Song number 0'), findsOneWidget);
      await tester.tap(find.text('Artists'));
      await frames(tester);
      await tester.tap(find.text('Tracks'));
      await frames(tester);
      expect(find.textContaining('Song number 0'), findsOneWidget);
    });
  }
}
