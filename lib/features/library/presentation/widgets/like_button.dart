import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/library_providers.dart';

/// Heart icon reflecting (and toggling) whether a track is in Liked Songs.
/// Flips immediately on tap rather than waiting for the round-trip —
/// reverts back if the API call fails.
class LikeButton extends ConsumerStatefulWidget {
  const LikeButton({super.key, required this.trackId, this.size = 22});

  final String trackId;
  final double size;

  @override
  ConsumerState<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends ConsumerState<LikeButton> {
  bool? _optimistic;

  @override
  Widget build(BuildContext context) {
    final serverValue =
        ref.watch(isTrackSavedProvider(widget.trackId)).valueOrNull ?? false;
    final isLiked = _optimistic ?? serverValue;
    final accent = Theme.of(context).colorScheme.primary;

    return IconButton(
      iconSize: widget.size,
      visualDensity: VisualDensity.compact,
      icon: Icon(
        isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        color: isLiked ? accent : Colors.white.withValues(alpha: .7),
      ),
      onPressed: () async {
        final target = !isLiked;
        setState(() => _optimistic = target);
        try {
          await ref.read(likeControllerProvider.notifier).toggle(
                trackId: widget.trackId,
                currentlyLiked: isLiked,
              );
        } catch (e) {
          if (mounted) setState(() => _optimistic = isLiked);
          if (!context.mounted) return;
          // Spotify restricts Save/Remove Tracks for apps not approved for
          // Extended Quota Mode (confirmed via direct API testing) — this
          // is permanent, not a transient failure, so say so plainly.
          final isForbidden = e is DioException && e.response?.statusCode == 403;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isForbidden
                    ? "Liked Songs isn't available yet — Spotify restricts "
                        'this for apps pending approval.'
                    : "Couldn't update Liked Songs.",
              ),
            ),
          );
        }
      },
    );
  }
}
