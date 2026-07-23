import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/player_providers.dart';
import '../screens/now_playing_screen.dart';

/// Plays [spotifyUri], connecting to the Spotify app first if needed, and
/// surfaces a SnackBar on failure (app not installed, connection refused,
/// etc.) instead of failing silently.
Future<void> playTrackWithFeedback(
  BuildContext context,
  WidgetRef ref,
  String spotifyUri,
) async {
  try {
    await ref.read(playerControllerProvider.notifier).playUri(spotifyUri);
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
    );
  }
}

/// Same as [playTrackWithFeedback], then expands straight into
/// [NowPlayingScreen] — used where tapping a track is expected to jump
/// into the full player (e.g. search results) rather than just start
/// playback in the background.
Future<void> playTrackAndOpenNowPlaying(
  BuildContext context,
  WidgetRef ref,
  String spotifyUri,
) async {
  await playTrackWithFeedback(context, ref, spotifyUri);
  if (!context.mounted) return;
  // rootNavigator: true — callers may live inside a StatefulShellRoute
  // branch's own nested Navigator (e.g. the search tab), which only
  // covers the body area. Pushing there would leave the mini player and
  // bottom nav bar (owned by AppShell, outside that nested Navigator)
  // visible on top of the "full screen" player.
  Navigator.of(context, rootNavigator: true).push(NowPlayingScreen.route());
}
