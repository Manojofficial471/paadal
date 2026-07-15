import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:paadal/main.dart';

void main() {
  testWidgets('App boots to splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: PaadalApp()));
    // flutter_animate defers the animation start by one zero-duration
    // timer; nudge the fake clock so it fires instead of leaking.
    await tester.pump(Duration.zero);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Paadal'), findsOneWidget);
  });
}
