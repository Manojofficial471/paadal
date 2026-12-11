import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paadal/features/home/presentation/providers/home_providers.dart';
import 'package:paadal/features/player/presentation/providers/player_providers.dart';
import 'package:paadal/features/player/presentation/screens/now_playing_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/fake_player.dart';

/// The player animates forever (ambient orbs, equalizer), so these tests
/// advance a fixed amount of time instead of waiting to "settle".
Future<void> settle(WidgetTester t) async {
  // Several frames: route pushes/pops and springs need more than one.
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

  Future<FakePlayerController> open(WidgetTester tester, _Phone phone) async {
    tester.view.physicalSize = phone.size * 3;
    tester.view.devicePixelRatio = 3;
    // Real notch / home-bar insets — without these the screen has ~80px
    // more room than on a device, which hid a 28px overflow on iPhone 16e.
    tester.view.padding = FakeViewPadding(
      top: phone.top * 3,
      bottom: phone.bottom * 3,
    );
    tester.view.viewPadding = tester.view.padding;
    addTearDown(tester.view.reset);

    final controller = FakePlayerController(playingState());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakePlayerOverrides(controller),
          // No network in tests.
          queueProvider.overrideWith((ref) async => const []),
          recentlyPlayedProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      Navigator.of(context).push(NowPlayingScreen.route()),
                  child: const Text('open player'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open player'));
    await settle(tester);
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    return controller;
  }

  for (final phone in _phones) {
    testWidgets('lays out with long titles @ ${phone.name}', (tester) async {
      await open(tester, phone);
      expect(find.textContaining('Enna Nadanthalum'), findsOneWidget);
    });

    testWidgets('scrubber: drag seeks @ ${phone.name}', (tester) async {
      final controller = await open(tester, phone);
      final bar = find.bySemanticsLabel('Playback position');
      final rect = tester.getRect(bar);
      // Drag from the left edge to ~75% along the track.
      final g = await tester.startGesture(
        rect.centerLeft + const Offset(20, 0),
      );
      await g.moveTo(Offset(rect.left + rect.width * .75, rect.center.dy));
      await tester.pump();
      await g.up();
      await settle(tester);
      final seek = controller.calls.singleWhere((c) => c.startsWith('seek:'));
      final secs = int.parse(seek.split(':')[1]);
      expect(secs, inInclusiveRange(150, 170), reason: '75% of 3:34');
    });

    for (final group in [
      ['Previous', 'Pause', 'Next'], // on the curve
      ['Shuffle', 'Repeat', 'Like', 'Lyrics', 'Devices'], // glass pill
    ]) {
      testWidgets(
        '${group.join("/")}: on screen, none overlapping @ ${phone.name}',
        (tester) async {
          await open(tester, phone);
          final screen = Offset.zero & phone.size;
          final rects = [
            for (final l in group) tester.getRect(find.bySemanticsLabel(l)),
          ];
          for (var i = 0; i < rects.length; i++) {
            expect(
              screen.contains(rects[i].topLeft) &&
                  screen.contains(rects[i].bottomRight),
              isTrue,
              reason: '"${group[i]}" off screen: ${rects[i]}',
            );
            for (var j = i + 1; j < rects.length; j++) {
              expect(
                rects[i].overlaps(rects[j]),
                isFalse,
                reason:
                    '"${group[i]}" ${rects[i]} overlaps '
                    '"${group[j]}" ${rects[j]}',
              );
            }
          }
        },
      );
    }

    testWidgets('curve: previous / play-pause / next @ ${phone.name}', (
      tester,
    ) async {
      final controller = await open(tester, phone);
      for (final l in ['Previous', 'Pause', 'Next']) {
        await tester.tap(find.bySemanticsLabel(l));
        await settle(tester);
      }
      expect(controller.calls, ['previous', 'toggle', 'next']);
    });

    testWidgets(
      'pill like button and double-tap on the art both like @ ${phone.name}',
      (tester) async {
        await open(tester, phone);
        await tester.tap(find.bySemanticsLabel('Like'));
        await settle(tester);
        expect(find.bySemanticsLabel('Unlike'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Unlike'));
        await settle(tester);

        final art = find.bySemanticsLabel(RegExp('^Album art'));
        await tester.tap(art);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tap(art);
        await settle(tester);
        expect(
          find.bySemanticsLabel('Unlike'),
          findsOneWidget,
          reason: 'double-tap on the cover likes the song',
        );
      },
    );

    testWidgets('swiping the art skips @ ${phone.name}', (tester) async {
      final controller = await open(tester, phone);
      final art = find.bySemanticsLabel(RegExp('^Album art'));
      await tester.fling(art, const Offset(-200, 0), 1500);
      await settle(tester);
      await tester.fling(art, const Offset(200, 0), 1500);
      await settle(tester);
      expect(controller.calls, ['next', 'previous']);
    });

    testWidgets('control pill buttons work @ ${phone.name}', (tester) async {
      final controller = await open(tester, phone);
      await tester.tap(find.bySemanticsLabel('Shuffle'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Repeat'));
      await settle(tester);
      expect(controller.calls, containsAllInOrder(['shuffle', 'repeat']));
    });

    testWidgets(
      'touching the art tilts it without breaking anything @ ${phone.name}',
      (tester) async {
        await open(tester, phone);
        final art = find.textContaining('Enna Nadanthalum');
        final center = tester.getCenter(art) - const Offset(0, 220);
        final g = await tester.startGesture(center);
        await g.moveBy(const Offset(40, 30));
        await tester.pump(const Duration(milliseconds: 250));
        await g.up();
        await settle(tester);
        expect(find.byType(NowPlayingScreen), findsOneWidget);
      },
    );

    testWidgets(
      'short pull springs back, long pull dismisses @ ${phone.name}',
      (tester) async {
        await open(tester, phone);
        final title = find.textContaining('Enna Nadanthalum');

        await tester.drag(title, const Offset(0, 80));
        await settle(tester);
        expect(
          find.byType(NowPlayingScreen),
          findsOneWidget,
          reason: '80px is below the dismiss threshold',
        );

        await tester.drag(title, const Offset(0, 260));
        await settle(tester);
        expect(
          find.byType(NowPlayingScreen),
          findsNothing,
          reason: '260px pull should close the player',
        );
      },
    );
  }
}

typedef _Phone = ({String name, Size size, double top, double bottom});

const List<_Phone> _phones = [
  (name: 'iPhone 16e', size: Size(390, 844), top: 47, bottom: 34),
  (name: 'iPhone SE', size: Size(375, 667), top: 20, bottom: 0),
  (name: 'Android 360x780', size: Size(360, 780), top: 24, bottom: 16),
];
