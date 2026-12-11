import 'package:flutter/material.dart';

export '../../widgets/glass_surface.dart';

/// The app's tabs (order matches the router's shell branches), shared by
/// every nav style.
typedef NavItem = ({IconData icon, IconData activeIcon, String label});

const List<NavItem> kNavItems = [
  (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
  (
    icon: Icons.search_rounded,
    activeIcon: Icons.search_rounded,
    label: 'Search',
  ),
  (
    icon: Icons.library_music_outlined,
    activeIcon: Icons.library_music_rounded,
    label: 'Library',
  ),
  (
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
    label: 'Profile',
  ),
];

/// Accent lifted toward white so icons/labels stay readable on tinted glass
/// even when the album-art accent is dark.
Color readableAccent(Color accent) => Color.lerp(accent, Colors.white, .35)!;

const Color kInactiveIcon = Color(0x9EFFFFFF); // white @ 62%
