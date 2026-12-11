import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/widgets/state_placeholders.dart';
import 'section_header.dart';

/// One horizontally-scrolling Home section (Recently Played / Top Artists /
/// Your Playlists), driven directly off an [AsyncValue] so each section
/// loads, errors, and retries independently of its siblings.
class HomeSection<T> extends ConsumerWidget {
  const HomeSection({
    super.key,
    required this.title,
    required this.provider,
    required this.itemBuilder,
    required this.skeletonBuilder,
    required this.emptyMessage,
    this.skeletonCount = 6,
    this.baseAnimationDelayMs = 0,
  });

  final String title;
  final AutoDisposeFutureProvider<List<T>> provider;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final Widget Function(BuildContext context) skeletonBuilder;
  final String emptyMessage;
  final int skeletonCount;
  final int baseAnimationDelayMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncItems = ref.watch(provider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        SizedBox(
          // Room for the cards plus their soft shadows (a ListView clips).
          height: 226,
          child: asyncItems.when(
            loading: () => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
              itemCount: skeletonCount,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) => skeletonBuilder(context),
            ),
            error: (error, stackTrace) => ErrorState(
              message: friendlyErrorMessage(error),
              onRetry: () => ref.invalidate(provider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return EmptyState(message: emptyMessage);
              }
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  return itemBuilder(context, items[index], index)
                      .animate()
                      .fadeIn(
                        delay:
                            (baseAnimationDelayMs + index.clamp(0, 8) * 60).ms,
                        duration: 350.ms,
                      )
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutCubic);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
