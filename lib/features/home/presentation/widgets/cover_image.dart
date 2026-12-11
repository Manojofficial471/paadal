import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';

/// Rounded network cover with a shimmer while loading and an icon
/// placeholder if missing — shared by the Home cards.
class CoverImage extends StatelessWidget {
  const CoverImage({
    super.key,
    required this.url,
    required this.size,
    required this.radius,
    required this.placeholderIcon,
  });

  final String? url;
  final double size;
  final double radius;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: AppTheme.surfaceVariant,
      child: Icon(placeholderIcon),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null
          ? placeholder
          : CachedNetworkImage(
              imageUrl: url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              placeholder: (_, _) =>
                  ShimmerBox(width: size, height: size, borderRadius: radius),
              errorWidget: (_, _, _) => placeholder,
            ),
    );
  }
}

/// Soft drop shadow for a rounded cover.
List<BoxShadow> coverShadow(Color accent) => [
  BoxShadow(
    color: Colors.black.withValues(alpha: .45),
    blurRadius: 16,
    offset: const Offset(0, 8),
  ),
  BoxShadow(
    color: accent.withValues(alpha: .10),
    blurRadius: 20,
    spreadRadius: -4,
  ),
];
