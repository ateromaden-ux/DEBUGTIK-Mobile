import 'dart:ui';

import 'package:flutter/material.dart';

import '../pages/home_page.dart';
import '../pages/lab_test_page.dart';
import '../pages/progres_page.dart';
import '../pages/test_page.dart';
import '../theme/app_colors.dart';

/// Sumber data tab navigasi
const List<_NavItem> _kNavItems = [
  _NavItem(
    icon: Icons.menu_book_outlined,
    activeIcon: Icons.menu_book_rounded,
    label: 'Modul',
  ),
  _NavItem(
    icon: Icons.quiz_outlined,
    activeIcon: Icons.quiz_rounded,
    label: 'Kuis',
  ),
  _NavItem(
    icon: Icons.terminal_outlined,
    activeIcon: Icons.terminal_rounded,
    label: 'Lab Test',
  ),
  _NavItem(
    icon: Icons.leaderboard_outlined,
    activeIcon: Icons.leaderboard_rounded,
    label: 'Progres',
  ),
];

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Capsule navigation bar for the app's four primary destinations.
class AppBottomNav extends StatelessWidget {
  final int currentIndex;

  const AppBottomNav({super.key, required this.currentIndex});

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pages = <Widget>[
      const HomePage(),
      const TestPage(),
      const LabTestPage(),
      const ProgresPage(),
    ];

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, animation, _) => pages[index],
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(999);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        height: 68 + bottomInset,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.12),
              blurRadius: 20,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: isDark ? 12 : 18,
              sigmaY: isDark ? 12 : 18,
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [
                          AppColors.slate700.withValues(alpha: 0.82),
                          AppColors.slate900.withValues(alpha: 0.78),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.82),
                          AppColors.sky100.withValues(alpha: 0.74),
                        ],
                ),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.86),
                  width: 1.2,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(6, 6, 6, bottomInset + 6),
                child: Row(
                  children: [
                    for (var index = 0; index < _kNavItems.length; index++)
                      _NavigationDestination(
                        item: _kNavItems[index],
                        selected: currentIndex == index,
                        flex: currentIndex == index ? 4 : 2,
                        colorScheme: colorScheme,
                        isDark: isDark,
                        onTap: () => _onTap(context, index),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationDestination extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final int flex;
  final ColorScheme colorScheme;
  final bool isDark;
  final VoidCallback onTap;

  const _NavigationDestination({
    required this.item,
    required this.selected,
    required this.flex,
    required this.colorScheme,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = selected
        ? (isDark ? AppColors.sky200 : AppColors.primaryBlue)
        : (isDark ? AppColors.slate100 : AppColors.slate700);
    final selectedFill = isDark
        ? AppColors.sky500.withValues(alpha: 0.24)
        : colorScheme.primary.withValues(alpha: 0.12);

    return Expanded(
      flex: flex,
      child: Semantics(
        button: true,
        selected: selected,
        label: item.label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 56,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? 12 : 0,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? selectedFill : Colors.transparent,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 23,
                        color: iconColor,
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: iconColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
