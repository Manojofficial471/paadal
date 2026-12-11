import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paadal/features/player/data/notification_audio_handler.dart';
import 'package:paadal/features/player/presentation/providers/player_providers.dart';
import 'package:paadal/features/player/presentation/widgets/mini_player.dart';
import '../helpers/fake_player.dart';

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

  Future<FakePlayerController> pump(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final controller = FakePlayerController(playingState());
    await tester.pumpWidget(
      ProviderScope(
        overrides: fakePlayerOverrides(controller),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 100),
                child: MiniPlayer(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(
      const Duration(milliseconds: 700),
    ); // equalizer never settles
    return controller;
  }

  testWidgets('hidden when nothing is playing', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          paadalAudioHandlerProvider.overrideWithValue(PaadalAudioHandler()),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(body: Center(child: MiniPlayer())),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(GestureDetector), findsNothing);
  });

  for (final width in [390.0, 360.0]) {
    testWidgets(
      'lays out with long titles; play orb toggles @ ${width.toInt()}pt',
      (tester) async {
        final controller = await pump(tester, width);
        await tester.tap(find.bySemanticsLabel('Pause'));
        await tester.pump(
          const Duration(milliseconds: 700),
        ); // equalizer never settles
        expect(controller.calls, ['toggle']);
      },
    );

    testWidgets(
      'swipe left skips, swipe right goes back @ ${width.toInt()}pt',
      (tester) async {
        final controller = await pump(tester, width);
        final card = find.byType(MiniPlayer);
        await tester.drag(card, const Offset(-140, 0));
        await tester.pump(
          const Duration(milliseconds: 700),
        ); // equalizer never settles
        await tester.drag(card, const Offset(140, 0));
        await tester.pump(
          const Duration(milliseconds: 700),
        ); // equalizer never settles
        expect(controller.calls, ['next', 'previous']);
      },
    );
  }
}
