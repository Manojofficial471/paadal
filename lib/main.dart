import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/accent_color_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/player/data/notification_audio_handler.dart';
import 'features/player/presentation/providers/player_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Sets up the Android media-style notification / lock-screen card. Must
  // happen before ProviderScope exists — PlayerController reads the
  // resulting handler (via provider override) to push playback state into
  // it and wire its controls back to real Spotify playback.
  final audioHandler = await AudioService.init(
    builder: () => PaadalAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.paadal.app.playback',
      androidNotificationChannelName: 'Paadal playback',
      androidNotificationIcon: 'mipmap/ic_launcher',
      androidShowNotificationBadge: true,
      androidStopForegroundOnPause: false,
      notificationColor: AppTheme.defaultAccent,
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        paadalAudioHandlerProvider.overrideWithValue(audioHandler),
      ],
      child: const PaadalApp(),
    ),
  );
}

class PaadalApp extends ConsumerWidget {
  const PaadalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final accent = ref.watch(accentColorProvider);

    return MaterialApp.router(
      title: 'Paadal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(accent: accent),
      routerConfig: router,
      // Cross-fades the whole ThemeData (accent color, derived scheme, etc.)
      // over ~600ms instead of snapping the instant a new track's palette
      // is extracted.
      builder: (context, child) => AnimatedTheme(
        data: Theme.of(context),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
        child: child!,
      ),
    );
  }
}
