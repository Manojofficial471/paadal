import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paadal/core/router/nav/dock_nav.dart';
import 'package:paadal/core/router/nav/orb_nav.dart';

/// Renders each nav style at real phone widths, switches through every
/// tab with real taps/gestures, and fails on overflow, a missed tap, or a
/// tab placed off-screen.
void main() {
  // A tap that misses its target must fail the test, not just warn.
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

  const labels = ['Home', 'Search', 'Library', 'Profile'];
  // 390 = iPhone 16e / 15 / 14; 360 = common small Android width.
  const widths = [390.0, 360.0];

  void setScreen(WidgetTester tester, double width) {
    tester.view.physicalSize = Size(width, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Widget host(
    Widget Function(int, ValueChanged<int>) build,
    int Function() get,
    void Function(int) set,
  ) {
    // ProviderScope: the orb publishes its open state for the mini player.
    return ProviderScope(
      child: MaterialApp(
        theme: ThemeData.dark(),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Stack(
              // Fill the screen; otherwise the Stack shrinks to 0x0.
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Colors.deepPurple),
                build(get(), (i) => setState(() => set(i))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  for (final width in widths) {
    testWidgets('dock: tap every tab @ ${width.toInt()}pt', (tester) async {
      setScreen(tester, width);
      var index = 0;
      await tester.pumpWidget(
        host(
          (i, on) => Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: DockNav(currentIndex: i, onSelect: on),
          ),
          () => index,
          (i) => index = i,
        ),
      );
      await tester.pumpAndSettle();
      for (final i in [1, 2, 3, 0]) {
        await tester.tap(find.bySemanticsLabel(labels[i]));
        await tester.pumpAndSettle();
        expect(index, i, reason: 'tapping "${labels[i]}"');
      }
    });

    testWidgets(
      'dock: slide across selects where finger lifts @ ${width.toInt()}pt',
      (tester) async {
        setScreen(tester, width);
        var index = 0;
        await tester.pumpWidget(
          host(
            (i, on) => Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: DockNav(currentIndex: i, onSelect: on),
            ),
            () => index,
            (i) => index = i,
          ),
        );
        await tester.pumpAndSettle();
        final from = tester.getCenter(find.bySemanticsLabel('Home'));
        final to = tester.getCenter(find.bySemanticsLabel('Library'));
        final gesture = await tester.startGesture(from);
        for (var s = 1; s <= 10; s++) {
          await gesture.moveTo(Offset.lerp(from, to, s / 10)!);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(index, 2);
      },
    );

    Future<int Function()> pumpOrb(WidgetTester tester) async {
      var index = 0;
      await tester.pumpWidget(
        host(
          (i, on) => Positioned.fill(
            child: OrbNav(currentIndex: i, onSelect: on, bottomPadding: 34),
          ),
          () => index,
          (i) => index = i,
        ),
      );
      await tester.pumpAndSettle();
      return () => index;
    }

    testWidgets(
      'orb: tap opens, every tab on screen, tap selects @ ${width.toInt()}pt',
      (tester) async {
        setScreen(tester, width);
        final index = await pumpOrb(tester);
        final screen = Offset.zero & Size(width, 844);

        for (final i in [1, 2, 3, 0]) {
          await tester.tap(find.bySemanticsLabel('Open navigation'));
          await tester.pumpAndSettle();
          for (final l in labels) {
            final r = tester.getRect(find.bySemanticsLabel(l));
            expect(
              screen.contains(r.topLeft) && screen.contains(r.bottomRight),
              isTrue,
              reason: '"$l" must be fully on screen, got $r',
            );
          }
          await tester.tap(find.bySemanticsLabel(labels[i]));
          await tester.pumpAndSettle();
          expect(index(), i, reason: 'tapping "${labels[i]}"');
          expect(
            find.bySemanticsLabel('Open navigation'),
            findsOneWidget,
            reason: 'arc folds back after picking',
          );
        }
      },
    );

    testWidgets(
      'orb: tabs evenly spaced, none overlapping @ ${width.toInt()}pt',
      (tester) async {
        setScreen(tester, width);
        await pumpOrb(tester);
        await tester.tap(find.bySemanticsLabel('Open navigation'));
        await tester.pumpAndSettle();
        // No tab's box (disc + label) may overlap another's.
        final rects = [
          for (final l in labels) tester.getRect(find.bySemanticsLabel(l)),
        ];
        for (var a = 0; a < rects.length; a++) {
          for (var b = a + 1; b < rects.length; b++) {
            expect(
              rects[a].overlaps(rects[b]),
              isFalse,
              reason:
                  '"${labels[a]}" overlaps "${labels[b]}": '
                  '${rects[a]} vs ${rects[b]}',
            );
          }
        }
        final centers = [
          for (final l in labels) tester.getCenter(find.bySemanticsLabel(l)),
        ];
        final gaps = [
          for (var i = 1; i < centers.length; i++)
            (centers[i] - centers[i - 1]).distance,
        ];
        for (final g in gaps) {
          expect(g, greaterThanOrEqualTo(94), reason: 'gaps $gaps');
          expect((g - gaps.first).abs(), lessThan(1), reason: 'uneven: $gaps');
        }
      },
    );

    testWidgets(
      'orb: long-press, slide to a tab, release selects it @ ${width.toInt()}pt',
      (tester) async {
        setScreen(tester, width);
        final index = await pumpOrb(tester);
        final orb = tester.getCenter(find.bySemanticsLabel('Open navigation'));

        final gesture = await tester.startGesture(orb);
        await tester.pump(
          OrbNav.longPressDuration + const Duration(milliseconds: 20),
        );
        await tester.pumpAndSettle(); // arc fully open, finger still down
        final target = tester.getCenter(find.bySemanticsLabel('Library'));
        for (var s = 1; s <= 12; s++) {
          await gesture.moveTo(Offset.lerp(orb, target, s / 12)!);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(index(), 2);
        expect(find.bySemanticsLabel('Open navigation'), findsOneWidget);
      },
    );

    testWidgets(
      'orb: drag straight out of the orb to a tab selects it @ ${width.toInt()}pt',
      (tester) async {
        setScreen(tester, width);
        final index = await pumpOrb(tester);
        final orb = tester.getCenter(find.bySemanticsLabel('Open navigation'));
        final gesture = await tester.startGesture(orb);
        // Start moving right away (no long-press wait) — the arc opens.
        // Move past Flutter's drag threshold (~36px) right away — no
        // long-press wait — and the arc opens.
        await gesture.moveBy(const Offset(-30, -30));
        await tester.pumpAndSettle();
        final target = tester.getCenter(find.bySemanticsLabel('Search'));
        for (var s = 1; s <= 12; s++) {
          await gesture.moveTo(Offset.lerp(orb, target, s / 12)!);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(index(), 1);
        expect(find.bySemanticsLabel('Open navigation'), findsOneWidget);
      },
    );

    testWidgets(
      'orb: long-press released on empty space stays open @ ${width.toInt()}pt',
      (tester) async {
        setScreen(tester, width);
        final index = await pumpOrb(tester);
        final orb = tester.getCenter(find.bySemanticsLabel('Open navigation'));
        final gesture = await tester.startGesture(orb);
        await tester.pump(
          OrbNav.longPressDuration + const Duration(milliseconds: 20),
        );
        await tester.pumpAndSettle();
        await gesture.moveTo(orb - const Offset(20, 20));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(index(), 0);
        expect(find.bySemanticsLabel('Close navigation'), findsOneWidget);
      },
    );
  }
}
