import 'package:flutter/material.dart';

import '../pages/home_page.dart';
import '../pages/lab_test_page.dart';
import '../pages/progres_page.dart';
import '../pages/test_page.dart';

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

/// Material 3 navigation bar for the app's four primary destinations.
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
    return SafeArea(
      top: false,
      child: NavigationBar(
        height: 80,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => _onTap(context, index),
        destinations: [
          for (final item in _kNavItems)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.activeIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
