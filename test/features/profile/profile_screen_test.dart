import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paadal/core/models/user_profile.dart';
import 'package:paadal/core/router/nav/nav_style.dart';
import 'package:paadal/features/home/presentation/providers/home_providers.dart';
import 'package:paadal/features/profile/presentation/screens/profile_screen.dart';

void main() {
  testWidgets('profile screen lays out and switches nav style', (tester) async {
    SharedPreferences.setMockInitialValues({});
    WidgetController.hitTestWarningShouldBeFatal = true;
    addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
    tester.view.physicalSize = const Size(360, 780) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        userProfileProvider.overrideWith(
          (ref) async => const UserProfile(
            id: 'u1',
            displayName: 'Manoj',
            email: 'manoj@example.com',
            product: 'free',
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Manoj'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Orb'), 200);
    await tester.tap(find.text('Orb'));
    await tester.pumpAndSettle();
    expect(container.read(navStyleProvider), NavStyle.orb);

    await tester.scrollUntilVisible(find.text('Log out'), 200);
    expect(find.text('Log out'), findsOneWidget);
  });
}
