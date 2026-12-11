import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'nav_common.dart';

/// macOS-dock style: while a finger is down, icons swell with a smooth
/// falloff around it; sliding across ticks a haptic at each tab and
/// releasing selects the nearest one. A glowing dot marks the current tab.
class DockNav extends StatefulWidget {
  const DockNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  State<DockNav> createState() => _DockNavState();
}

class _DockNavState extends State<DockNav> {
  static const _height = 70.0;
  static const _maxBoost = .55; // icon grows up to 1.55x
  static const _iconSize = 26.0;

  /// Finger x within the bar, or null when not touching.
  double? _touchX;
  int? _hoverIndex;

  int _indexAt(double x, double width) =>
      (x / (width / kNavItems.length)).floor().clamp(0, kNavItems.length - 1);

  void _track(double x, double width) {
    final index = _indexAt(x, width);
    if (index != _hoverIndex) {
      HapticFeedback.selectionClick();
      _hoverIndex = index;
    }
    setState(() => _touchX = x.clamp(0, width));
  }

  void _release(double width) {
    final x = _touchX;
    setState(() {
      _touchX = null;
      _hoverIndex = null;
    });
    if (x != null) widget.onSelect(_indexAt(x, width));
  }

  /// 0..1 closeness of the finger to item [i] (Gaussian falloff).
  double _closeness(int i, double width) {
    final x = _touchX;
    if (x == null) return 0;
    final itemWidth = width / kNavItems.length;
    final center = itemWidth * (i + .5);
    final d = (x - center) / itemWidth;
    return math.exp(-d * d * 1.6);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final active = readableAccent(accent);

    return GlassSurface(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final itemWidth = width / kNavItems.length;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: (d) => _track(d.localPosition.dx, width),
              onPanUpdate: (d) => _track(d.localPosition.dx, width),
              onPanEnd: (_) => _release(width),
              onPanCancel: () => _release(width),
              child: Stack(
                children: [
                  // Soft accent spotlight that follows the finger.
                  if (_touchX != null)
                    Positioned(
                      left: _touchX! - 60,
                      top: -30,
                      width: 120,
                      height: _height + 60,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                accent.withValues(alpha: .28),
                                accent.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      for (var i = 0; i < kNavItems.length; i++)
                        SizedBox(
                          width: itemWidth,
                          child: _DockIcon(
                            item: kNavItems[i],
                            selected: i == widget.currentIndex,
                            closeness: _closeness(i, width),
                            touching: _touchX != null,
                            activeColor: active,
                            accent: accent,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DockIcon extends StatelessWidget {
  const _DockIcon({
    required this.item,
    required this.selected,
    required this.closeness,
    required this.touching,
    required this.activeColor,
    required this.accent,
  });

  final NavItem item;
  final bool selected;
  final double closeness;
  final bool touching;
  final Color activeColor;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final scale = 1 + _DockNavState._maxBoost * closeness;
    // Tracks the finger 1:1 while touching; springs back on release.
    final duration = touching
        ? const Duration(milliseconds: 60)
        : const Duration(milliseconds: 380);
    final curve = touching ? Curves.linear : Curves.easeOutBack;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedSlide(
            offset: Offset(0, -.18 * closeness),
            duration: duration,
            curve: curve,
            child: AnimatedScale(
              scale: scale,
              duration: duration,
              curve: curve,
              child: Icon(
                selected ? item.activeIcon : item.icon,
                size: _DockNavState._iconSize,
                color: selected || closeness > .6 ? activeColor : kInactiveIcon,
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Glowing dot under the current tab.
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            width: selected ? 5 : 0,
            height: 5,
            decoration: BoxDecoration(
              color: activeColor,
              shape: BoxShape.circle,
              boxShadow: [
                if (selected)
                  BoxShadow(
                    color: accent.withValues(alpha: .8),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
