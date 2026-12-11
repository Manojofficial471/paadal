import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'nav_style.dart';

/// Every [NavStyle] as a selectable card. Picking one applies it instantly
/// (the bar re-animates at the bottom of the screen) and saves it.
class NavStyleOptions extends ConsumerWidget {
  const NavStyleOptions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(navStyleProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      children: [
        for (final style in NavStyle.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _StyleTile(
              style: style,
              selected: style == current,
              accent: accent,
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(navStyleProvider.notifier).set(style);
              },
            ),
          ),
      ],
    );
  }
}

class _StyleTile extends StatelessWidget {
  const _StyleTile({
    required this.style,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final NavStyle style;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: selected
            ? accent.withValues(alpha: .16)
            : Colors.white.withValues(alpha: .04),
        border: Border.all(
          color: selected
              ? accent.withValues(alpha: .6)
              : Colors.white.withValues(alpha: .06),
        ),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Icon(style.icon, color: selected ? accent : Colors.white70),
        title: Text(
          style.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(style.description),
        trailing: AnimatedScale(
          scale: selected ? 1 : 0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          child: Icon(Icons.check_circle_rounded, color: accent),
        ),
      ),
    );
  }
}
