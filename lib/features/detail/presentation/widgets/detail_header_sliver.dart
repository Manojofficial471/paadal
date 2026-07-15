import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// SliverAppBar with a parallax-ish [FlexibleSpaceBar]: the cover art
/// scales/scrolls with the collapse, a blurred duplicate fills the space
/// behind it, and a bottom scrim keeps the title legible as it collapses
/// into the app bar. Wrapped in a [Hero] so it morphs from whichever card
/// (Home/Search) the user tapped to get here.
class DetailHeaderSliver extends StatelessWidget {
  const DetailHeaderSliver({
    super.key,
    required this.heroTag,
    required this.imageUrl,
    required this.title,
    required this.subtitle,
    this.placeholderIcon = Icons.album_rounded,
  });

  final String heroTag;
  final String? imageUrl;
  final String title;
  final String subtitle;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final expandedHeight = MediaQuery.of(context).size.width * 0.9 + 80;

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: expandedHeight,
      backgroundColor: AppTheme.background,
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [
          StretchMode.zoomBackground,
          StretchMode.blurBackground,
        ],
        titlePadding: const EdgeInsets.only(left: 56, right: 16, bottom: 16),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl != null)
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: CachedNetworkImage(
                  imageUrl: imageUrl!,
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.35),
                  colorBlendMode: BlendMode.darken,
                ),
              )
            else
              Container(color: AppTheme.surfaceVariant),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 48, bottom: 72),
                child: Hero(
                  tag: heroTag,
                  child: Material(
                    elevation: 12,
                    borderRadius: BorderRadius.circular(8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: imageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: imageUrl!,
                              width: 220,
                              height: 220,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 220,
                              height: 220,
                              color: AppTheme.surfaceVariant,
                              child: Icon(placeholderIcon, size: 56),
                            ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppTheme.background.withValues(alpha: 0.9),
                    ],
                  ),
                ),
                child: Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
