import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/models/album.dart';
import '../../../../core/models/artist.dart';
import '../../../../core/models/playlist.dart';
import '../../../../core/models/track.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/state_placeholders.dart';
import '../../../player/presentation/utils/play_track_action.dart';
import '../../../player/presentation/utils/track_actions_sheet.dart';
import '../../domain/search_results.dart';
import '../providers/recent_searches_providers.dart';
import '../providers/search_providers.dart';
import '../widgets/search_result_row.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _isFocused = false;

  static const _tabLabels = ['Tracks', 'Albums', 'Artists', 'Playlists'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabLabels.length, vsync: this);
    _focusNode.addListener(() {
      setState(() => _isFocused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      // Bottom left to the lists so results scroll under the glass nav bar.
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text(
                'Search',
                style: Theme.of(
                  context,
                ).textTheme.displayLarge?.copyWith(fontSize: 30),
              ),
            ).animate().fadeIn(duration: 300.ms),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                // Accent ring + glow when focused, around a glass capsule.
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _isFocused
                        ? accent.withValues(alpha: .8)
                        : Colors.transparent,
                    width: 1.6,
                  ),
                  boxShadow: [
                    if (_isFocused)
                      BoxShadow(
                        color: accent.withValues(alpha: .28),
                        blurRadius: 22,
                      ),
                  ],
                ),
                child: GlassSurface(
                  borderRadius: BorderRadius.circular(20),
                  tint: .3,
                  shadow: false,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Songs, artists, albums, playlists',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: .45),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: _isFocused
                            ? accent
                            : Colors.white.withValues(alpha: .6),
                      ),
                      suffixIcon: _controller.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 20),
                              onPressed: () {
                                _controller.clear();
                                ref.read(searchQueryProvider.notifier).clear();
                                setState(() {});
                              },
                            ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onChanged: (value) {
                      ref.read(searchQueryProvider.notifier).onChanged(value);
                      setState(() {}); // refresh clear-button visibility
                    },
                  ),
                ),
              ),
            ),
            if (query.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _SlidingTabSelector(
                  controller: _tabController,
                  labels: _tabLabels,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _ResultsTab<Track>(
                      extractor: (r) => r.tracks,
                      isCircleImage: false,
                      placeholderIcon: Icons.music_note_rounded,
                      rowFor: (t) => (
                        title: t.name,
                        subtitle: t.artistNames,
                        imageUrl: t.imageUrl,
                        onTap: () {
                          ref.read(recentSearchesProvider.notifier).add(t);
                          playTrackAndOpenNowPlaying(context, ref, t.uri);
                        },
                        onLongPress: () => showTrackActionsSheet(
                          context,
                          ref,
                          uri: t.uri,
                          title: t.name,
                        ),
                        heroTag: null,
                        favoriteTrack: t,
                      ),
                      emptyMessage: 'No matching tracks.',
                    ),
                    _ResultsTab<Album>(
                      extractor: (r) => r.albums,
                      isCircleImage: false,
                      placeholderIcon: Icons.album_rounded,
                      rowFor: (a) => (
                        title: a.name,
                        subtitle: a.artistNames,
                        imageUrl: a.imageUrl,
                        onTap: () => context.push(AppRoutes.album(a.id)),
                        onLongPress: null,
                        heroTag: 'cover-${a.id}',
                        favoriteTrack: null,
                      ),
                      emptyMessage: 'No matching albums.',
                    ),
                    _ResultsTab<Artist>(
                      extractor: (r) => r.artists,
                      isCircleImage: true,
                      placeholderIcon: Icons.person_rounded,
                      rowFor: (a) => (
                        title: a.name,
                        subtitle: 'Artist',
                        imageUrl: a.imageUrl,
                        onTap: () => context.push(AppRoutes.artist(a.id)),
                        onLongPress: null,
                        heroTag: null,
                        favoriteTrack: null,
                      ),
                      emptyMessage: 'No matching artists.',
                    ),
                    _ResultsTab<Playlist>(
                      extractor: (r) => r.playlists,
                      isCircleImage: false,
                      placeholderIcon: Icons.queue_music_rounded,
                      rowFor: (p) => (
                        title: p.name,
                        subtitle: 'By ${p.ownerName}',
                        imageUrl: p.imageUrl,
                        onTap: () => context.push(AppRoutes.playlist(p.id)),
                        onLongPress: null,
                        heroTag: 'cover-${p.id}',
                        favoriteTrack: null,
                      ),
                      emptyMessage: 'No matching playlists.',
                    ),
                  ],
                ),
              ),
            ] else
              const Expanded(child: _RecentSearches()),
          ],
        ),
      ),
    );
  }
}

/// Pill-style tab selector with a continuously sliding accent indicator —
/// tracks [controller.animation] directly so the pill follows mid-swipe
/// drags on [TabBarView], not just discrete taps.
class _SlidingTabSelector extends StatelessWidget {
  const _SlidingTabSelector({required this.controller, required this.labels});

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    final onAccent = accent.computeLuminance() > .45
        ? Colors.black
        : Colors.white;
    return GlassSurface(
      borderRadius: BorderRadius.circular(20),
      tint: .3,
      shadow: false,
      child: Container(
        height: 42,
        padding: const EdgeInsets.all(4),
        child: AnimatedBuilder(
          animation: controller.animation!,
          builder: (context, _) {
            final value = controller.animation!.value;
            return LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / labels.length;
                return Stack(
                  children: [
                    Positioned(
                      left: itemWidth * value,
                      width: itemWidth,
                      top: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color.lerp(accent, Colors.white, .2)!,
                              accent,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: .5),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < labels.length; i++)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => controller.animateTo(i),
                              child: Center(
                                child: Text(
                                  labels[i],
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: (value - i).abs() < 0.5
                                        ? onAccent
                                        : Colors.white.withValues(alpha: .65),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _RecentSearches extends ConsumerWidget {
  const _RecentSearches();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentSearchesProvider);

    if (recent.isEmpty) {
      return const EmptyState(
        icon: Icons.search_rounded,
        message: 'Search for songs, artists,\nalbums and playlists.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent searches',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(recentSearchesProvider.notifier).clear(),
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.only(
              top: 4,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            itemCount: recent.length,
            itemBuilder: (context, index) {
              final t = recent[index];
              return SearchResultRow(
                title: t.name,
                subtitle: t.artistNames,
                imageUrl: t.imageUrl,
                onTap: () {
                  ref.read(recentSearchesProvider.notifier).add(t);
                  playTrackAndOpenNowPlaying(context, ref, t.uri);
                },
                onLongPress: () =>
                    ref.read(recentSearchesProvider.notifier).remove(t.id),
                favoriteTrack: t,
              );
            },
          ),
        ),
      ],
    );
  }
}

typedef _RowData = ({
  String title,
  String subtitle,
  String? imageUrl,
  VoidCallback? onTap,
  VoidCallback? onLongPress,
  String? heroTag,
  Track? favoriteTrack,
});

class _ResultsTab<T> extends ConsumerWidget {
  const _ResultsTab({
    required this.extractor,
    required this.rowFor,
    required this.isCircleImage,
    required this.placeholderIcon,
    required this.emptyMessage,
  });

  final List<T> Function(SearchResults) extractor;
  final _RowData Function(T) rowFor;
  final bool isCircleImage;
  final IconData placeholderIcon;
  final String emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncResults = ref.watch(searchResultsProvider);

    return asyncResults.when(
      loading: () => ListView.builder(
        padding: EdgeInsets.only(
          top: 8,
          bottom: MediaQuery.paddingOf(context).bottom + 16,
        ),
        itemCount: 8,
        itemBuilder: (context, index) =>
            SearchResultRowSkeleton(isCircleImage: isCircleImage),
      ),
      error: (error, stackTrace) => ErrorState(
        message: friendlyErrorMessage(error),
        onRetry: () => ref.invalidate(searchResultsProvider),
      ),
      data: (results) {
        final items = extractor(results);
        if (items.isEmpty) {
          return EmptyState(message: emptyMessage);
        }
        return ListView.builder(
          padding: EdgeInsets.only(
            top: 8,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final row = rowFor(items[index]);
            return SearchResultRow(
                  title: row.title,
                  subtitle: row.subtitle,
                  imageUrl: row.imageUrl,
                  isCircleImage: isCircleImage,
                  placeholderIcon: placeholderIcon,
                  onTap: row.onTap,
                  onLongPress: row.onLongPress,
                  heroTag: row.heroTag,
                  favoriteTrack: row.favoriteTrack,
                )
                .animate()
                .fadeIn(delay: (index.clamp(0, 10) * 30).ms, duration: 250.ms)
                .slideX(begin: 0.05, end: 0, curve: Curves.easeOutCubic);
          },
        );
      },
    );
  }
}
