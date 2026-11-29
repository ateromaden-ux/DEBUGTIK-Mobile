import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/widgets/progress/leaderboard_card.dart';

void main() {
  testWidgets('leaderboard card shows ten entries and opens all rankings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    var opened = false;
    final leaderboard = List<Map<String, dynamic>>.generate(
      12,
      (index) => {
        'rank': index + 1,
        'name': 'Siswa ${index + 1}',
        'kelas': 'X-A',
        'avg_nilai': 90 - index.toDouble(),
        'kuis_count': 3,
        'is_me': false,
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              LeaderboardCard(
                leaderboard: leaderboard,
                onTap: () => opened = true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Siswa 10'), findsOneWidget);
    expect(find.text('Siswa 11'), findsNothing);
    expect(find.text('Lihat semua peringkat'), findsOneWidget);

    await tester.tap(find.text('Lihat semua peringkat'));
    expect(opened, isTrue);
  });

  testWidgets(
    'leaderboard card keeps the all-rankings action with fewer than ten entries',
    (tester) async {
      var opened = false;
      final leaderboard = List<Map<String, dynamic>>.generate(
        2,
        (index) => {
          'rank': index + 1,
          'name': 'Siswa ${index + 1}',
          'kelas': 'X-A',
          'avg_nilai': 90 - index.toDouble(),
          'kuis_count': 3,
          'is_me': false,
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LeaderboardCard(
              leaderboard: leaderboard,
              onTap: () => opened = true,
            ),
          ),
        ),
      );

      expect(find.text('Siswa 1'), findsOneWidget);
      expect(find.text('Siswa 2'), findsOneWidget);
      expect(find.text('Lihat semua peringkat'), findsOneWidget);

      await tester.tap(find.text('Lihat semua peringkat'));
      expect(opened, isTrue);
    },
  );
}
