import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/player/domain/player_ui_state.dart';
import '../../features/player/presentation/providers/player_providers.dart';
import '../../features/player/presentation/widgets/mini_player.dart';
import 'nav/dock_nav.dart';
import 'nav/nav_style.dart';
import 'nav/orb_nav.dart';

/// Hosts the tab pages and the bottom navigation, drawn in whichever
/// [NavStyle] the user picked (Settings → Navigation style; see
/// `nav/`). Every style floats over the content (`extendBody`), which
/// scrolls underneath so the glass blur has something to show.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(playerControllerProvider.notifier).connect();
    });
  }

  void _onDestinationSelected(int index) {
    HapticFeedback.lightImpact();

    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Connecting to the Spotify app can fail (not installed, not signed in,
    // no Premium). Say so instead of silently showing no mini player.
    ref.listen(playerControllerProvider.select((s) => s.connectionStatus), (
      previous,
      next,
    ) {
      if (next != PlayerConnectionStatus.error) return;
      final message =
          ref.read(playerControllerProvider).connectionError ??
          "Couldn't connect to the Spotify app.";
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () =>
                  ref.read(playerControllerProvider.notifier).connect(),
            ),
          ),
        );
    });

    final style = ref.watch(navStyleProvider);
    final index = widget.navigationShell.currentIndex;
    // Device safe-area inset (read above the Scaffold, before extendBody
    // adds the bar's own height to it).
    final hasTrack = ref.watch(
      playerControllerProvider.select((s) => s.hasTrack),
    );
    // Where the bottom bar area sits: SafeArea(minimum: 14) takes the
    // *larger* of the home-bar inset and 14 — read above the Scaffold,
    // before extendBody adds the bar's own height to it.
    final barBottom = math.max(MediaQuery.paddingOf(context).bottom, 14.0);
    // Orb vertically centred on a mini player sitting in that area, so it
    // nests exactly in the notch — and stays put whether or not anything
    // is playing.
    final orbBottom = barBottom + (MiniPlayer.height - OrbNav.orbSize) / 2;

    final Widget bar = switch (style) {
      NavStyle.dock => DockNav(
        currentIndex: index,
        onSelect: _onDestinationSelected,
      ),
      // The orb lives in the body overlay below; the bar area only reserves
      // its space so page content pads for it.
      NavStyle.orb =>
        hasTrack
            // The orb nests in a notch cut into the mini player's right end.
            ? const MiniPlayer(
                notchRadius: OrbNav.orbSize / 2 + 6,
                notchCenterFromRight: OrbNav.orbSize / 2,
              )
            // Nothing playing: just reserve the orb's space for page padding.
            : const SizedBox(height: OrbNav.reservedHeight),
    };

    return Scaffold(
      extendBody: true,
      body: style == NavStyle.orb
          ? Stack(
              children: [
                widget.navigationShell,
                Positioned.fill(
                  child: OrbNav(
                    currentIndex: index,
                    onSelect: _onDestinationSelected,
                    bottomPadding: orbBottom,
                  ),
                ),
              ],
            )
          : widget.navigationShell,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .3),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: Column(
            key: ValueKey(style),
            mainAxisSize: MainAxisSize.min,
            children: [
              // In Orb style the (notched) mini player *is* the bar.
              if (style != NavStyle.orb) ...[
                const MiniPlayer(),
                const SizedBox(height: 10),
              ],
              bar,
            ],
          ),
        ),
      ),
    );
  }
}
