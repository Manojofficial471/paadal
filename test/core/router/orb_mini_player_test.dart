import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:paadal/core/router/app_shell.dart';
import 'package:paadal/core/router/nav/nav_style.dart';
import 'package:paadal/core/router/nav/orb_nav.dart';
import 'package:paadal/features/home/presentation/providers/home_providers.dart';
import 'package:paadal/features/player/presentation/providers/player_providers.dart';
import 'package:paadal/features/player/domain/player_ui_state.dart';
import 'package:paadal/features/player/presentation/widgets/mini_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../helpers/fake_player.dart';

class _OrbStyle extends NavStyleController {
  @override
  NavStyle build() => NavStyle.orb;
}

typedef _Phone = ({String name, Size size, double top, double bottom});
const List<_Phone> _phones = [
  (name: 'iPhone 16e', size: Size(390, 844), top: 47, bottom: 34),
  (name: 'iPhone SE', size: Size(375, 667), top: 20, bottom: 0),
  (name: 'Android 360x780', size: Size(360, 780), top: 24, bottom: 16),
];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WidgetController.hitTestWarningShouldBeFatal = true;
  });
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

  Future<void> pumpShell(
    WidgetTester tester,
    _Phone phone,
    PlayerUiState playerState,
  ) async {
    tester.view.physicalSize = phone.size * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = FakeViewPadding(
      top: phone.top * 3,
      bottom: phone.bottom * 3,
    );
    tester.view.viewPadding = tester.view.padding;
    addTearDown(tester.view.reset);

    Widget page(String name) => Scaffold(body: Center(child: Text(name)));
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(navigationShell: shell),
          branches: [
            for (final p in ['home', 'search', 'library', 'profile'])
              StatefulShellBranch(
                routes: [GoRoute(path: '/$p', builder: (_, _) => page(p))],
              ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakePlayerOverrides(FakePlayerController(playerState)),
          navStyleProvider.overrideWith(_OrbStyle.new),
          // No network in tests (Now Playing reads these).
          queueProvider.overrideWith((ref) async => const []),
          recentlyPlayedProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp.router(
          theme: ThemeData.dark(),
          routerConfig: router,
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  for (final phone in _phones) {
    testWidgets('orb nests in the notch, centred @ ${phone.name}', (
      tester,
    ) async {
      await pumpShell(tester, phone, playingState());
      final orb = tester.getRect(find.bySemanticsLabel('Open navigation'));
      final mini = tester.getRect(find.byType(MiniPlayer));

      // Notch centre: orbSize/2 in from the mini player's right edge,
      // vertically centred.
      final notchCenter = Offset(
        mini.right - OrbNav.orbSize / 2,
        mini.center.dy,
      );
      expect(
        (orb.center - notchCenter).distance,
        lessThan(1),
        reason: 'orb ${orb.center} vs notch $notchCenter',
      );

      // The mini player's own play button stays clear of the orb.
      final play = tester.getRect(find.bySemanticsLabel('Pause'));
      expect(
        play.overlaps(orb),
        isFalse,
        reason: 'play $play overlaps orb $orb',
      );
      expect(play.right, lessThan(orb.left - 4));

      // Fully on screen.
      final screen = Offset.zero & phone.size;
      expect(
        screen.contains(mini.topLeft) && screen.contains(mini.bottomRight),
        isTrue,
      );
    });

    testWidgets(
      'orb stays put whether or not something plays @ ${phone.name}',
      (tester) async {
        await pumpShell(tester, phone, playingState());
        final withTrack = tester.getRect(
          find.bySemanticsLabel('Open navigation'),
        );
        await pumpShell(tester, phone, const PlayerUiState.initial());
        expect(find.byType(MiniPlayer), findsOneWidget); // renders nothing
        final without = tester.getRect(
          find.bySemanticsLabel('Open navigation'),
        );
        expect((withTrack.center - without.center).distance, lessThan(1));
      },
    );

    testWidgets(
      'opening the orb draws the mini player into it; closing restores it @ ${phone.name}',
      (tester) async {
        await pumpShell(tester, phone, playingState());
        Future<void> frames() async {
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        expect(find.bySemanticsLabel('Pause'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Open navigation'));
        await frames();
        expect(
          find.bySemanticsLabel('Pause'),
          findsNothing,
          reason: 'mini player collapsed into the orb',
        );

        await tester.tap(find.bySemanticsLabel('Close navigation'));
        await frames();
        expect(
          find.bySemanticsLabel('Pause'),
          findsOneWidget,
          reason: 'mini player grows back out',
        );
      },
    );

    testWidgets('orb still opens over the mini player @ ${phone.name}', (
      tester,
    ) async {
      await pumpShell(tester, phone, playingState());
      await tester.tap(find.bySemanticsLabel('Open navigation'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.bySemanticsLabel('Search'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('search'), findsOneWidget);
    });
  }
}
