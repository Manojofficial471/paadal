import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/player_providers.dart';
import 'play_track_action.dart';

/// Long-press context menu for a track row — "Play now" (replaces current
/// playback) or "Add to queue" (keeps playing what's current, appends this
/// after it).
Future<void> showTrackActionsSheet(
  BuildContext context,
  WidgetRef ref, {
  required String uri,
  required String title,
}) {
  return showModalBottomSheet<void>(
    context: context,
    // Over the whole app — inside a tab's navigator the floating nav bar
    // would be drawn on top of the sheet.
    useRootNavigator: true,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.play_arrow_rounded),
            title: const Text('Play now'),
            onTap: () {
              Navigator.of(sheetContext).pop();
              playTrackWithFeedback(context, ref, uri);
            },
          ),
          ListTile(
            leading: const Icon(Icons.playlist_add_rounded),
            title: const Text('Add to queue'),
            onTap: () async {
              Navigator.of(sheetContext).pop();
              try {
                await ref
                    .read(playerControllerProvider.notifier)
                    .addToQueue(uri);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added to queue')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        e.toString().replaceFirst('Exception: ', ''),
                      ),
                    ),
                  );
                }
              }
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
