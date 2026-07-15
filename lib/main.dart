import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/accent_color_provider.dart';
import 'core/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: PaadalApp()));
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
