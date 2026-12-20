import 'dart:ui';
import '../utility.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/physics.dart';

class SpringFloatingNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const SpringFloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<SpringFloatingNavBar> createState() => SpringFloatingNavBarState();
}

class SpringFloatingNavBarState extends State<SpringFloatingNavBar>
    with SingleTickerProviderStateMixin {
  static const _items = [
    (Icons.dashboard_outlined, Icons.dashboard, "Home"),
    (Icons.check_circle_outline, Icons.check_circle, "Tasks"),
    (Icons.people_outline, Icons.people, "Team"),
    (Icons.card_membership_outlined, Icons.card_membership, "Cards"),
    (Icons.assignment_outlined, Icons.assignment, "Docs"),
  ];

  /// Slightly under-damped: the pill settles with a soft, short overshoot
  /// instead of a visible wobble.
  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 380,
    ratio: 0.82,
  );

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController.unbounded(
      vsync: this,
      value: widget.currentIndex.toDouble(),
    );
  }

  @override
  void didUpdateWidget(covariant SpringFloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.currentIndex != widget.currentIndex) {
      // Start from the pill's current speed, so tapping again mid-flight
      // redirects it smoothly instead of stopping it dead first.
      _controller.animateWith(
        SpringSimulation(
          _spring,
          _controller.value,
          widget.currentIndex.toDouble(),
          _controller.velocity,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Blends the tab colours of the two tabs the pill is between.
  Color _pillColor(BuildContext context, double position) {
    final p = position.clamp(0.0, _items.length - 1.0);
    final from = p.floor();
    final to = p.ceil();
    final color = Color.lerp(
      tabColor(context, from),
      tabColor(context, to),
      p - from,
    )!;
    return Color.lerp(color.withValues(alpha: 0.8), Colors.black, 0.1)!;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = constraints.maxWidth / _items.length;

        return ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Stack(
                children: [
                  // Moving pill. Translating it (instead of changing its
                  // Positioned.left) only repaints, it never re-lays out.
                  Positioned(
                    left: 6,
                    top: 6,
                    bottom: 6,
                    width: itemWidth - 12,
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final v = _controller.value;
                          // 0 on a tab, 1 halfway between two tabs.
                          final between = (v - v.round()).abs() * 2;
                          return Transform.translate(
                            offset: Offset(v * itemWidth, 0),
                            child: Transform.scale(
                              scaleX: 1 + 0.18 * between,
                              scaleY: 1 - 0.06 * between,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: _pillColor(context, v),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  /// Touch Layer
                  Row(
                    children: List.generate(_items.length, (i) {
                      final selected = i == widget.currentIndex;
                      final item = _items[i];

                      return Expanded(
                        child: Semantics(
                          selected: selected,
                          button: true,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onTap(i);
                              },
                              borderRadius: BorderRadius.circular(28),
                              child: _NavItem(
                                selected: selected,
                                icon: item.$1,
                                selectedIcon: item.$2,
                                label: item.$3,
                                color: cs.onSurfaceVariant,
                                selectedColor: cs.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One tab. Colour, size, weight and opacity all ease between the selected
/// and unselected looks instead of switching in a single frame.
class _NavItem extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Color color;
  final Color selectedColor;

  const _NavItem({
    required this.selected,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.color,
    required this.selectedColor,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: selected ? 1 : 0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final c = Color.lerp(color, selectedColor, t)!;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.scale(
              scale: 1 + 0.15 * t,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.85, end: 1.0).animate(anim),
                    child: child,
                  ),
                ),
                child: Icon(
                  selected ? selectedIcon : icon,
                  key: ValueKey(selected),
                  size: 22,
                  color: c,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Opacity(
              opacity: 0.6 + 0.4 * t,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.lerp(
                    FontWeight.w400,
                    FontWeight.w600,
                    t,
                  ),
                  color: c,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
