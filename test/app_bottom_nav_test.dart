import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/widgets/app_bottom_nav.dart';

void main() {
  testWidgets('glass navigation reveals the selected tab label', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    const activeIcons = [
      Icons.menu_book_rounded,
      Icons.quiz_rounded,
      Icons.terminal_rounded,
      Icons.leaderboard_rounded,
    ];
    const inactiveIcons = [
      Icons.menu_book_outlined,
      Icons.quiz_outlined,
      Icons.terminal_outlined,
      Icons.leaderboard_outlined,
    ];
    const labels = ['Modul', 'Kuis', 'Lab Test', 'Progres'];
    for (final brightness in Brightness.values) {
      for (var index = 0; index < labels.length; index++) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: AppBottomNav(currentIndex: index),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsOneWidget);
        expect(find.text(labels[index]), findsOneWidget);
        expect(find.byIcon(activeIcons[index]), findsOneWidget);
        for (var otherIndex = 0; otherIndex < labels.length; otherIndex++) {
          if (otherIndex != index) {
            expect(find.text(labels[otherIndex]), findsNothing);
            expect(find.byIcon(inactiveIcons[otherIndex]), findsOneWidget);
          }
        }
        expect(tester.takeException(), isNull);
      }
    }
  });
}
