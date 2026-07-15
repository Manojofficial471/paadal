import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/player_providers.dart';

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
