import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Reusable bottom navigation bar with badge support
class R8edBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<BottomNavItem> items;

  const R8edBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: colorScheme.outline, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              _NavItem(
                index: i,
                label: items[i].label,
                icon: items[i].icon,
                currentIndex: currentIndex,
                badge: items[i].badge,
                onTap: onTap,
              ),
          ],
        ),
      ),
    );
  }
}

/// Individual bottom navigation item
class _NavItem extends StatelessWidget {
  final int index;
  final String label;
  final IconData icon;
  final int currentIndex;
  final int? badge;
  final ValueChanged<int> onTap;

  const _NavItem({
    required this.index,
    required this.label,
    required this.icon,
    required this.currentIndex,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = index == currentIndex;
    final textColor = isSelected
        ? const Color(0xFFE6B84E)
        : colorScheme.onSurface.withValues(alpha: 0.6);
    final b = badge;

    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(index),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 24, color: textColor),
                  if (b != null && b > 0)
                    Positioned(
                      right: -8,
                      top: -4,
                      child: Container(
                        constraints: const BoxConstraints(
                            minWidth: 15, minHeight: 15),
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE5484D),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          b > 9 ? '9+' : '$b',
                          style: GoogleFonts.montserrat(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Data class for bottom nav items
class BottomNavItem {
  final String label;
  final IconData icon;
  final int? badge;

  const BottomNavItem({
    required this.label,
    required this.icon,
    this.badge,
  });
}