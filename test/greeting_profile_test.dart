import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/user.dart';
import 'package:mobile_project/pages/profile_page.dart';
import 'package:mobile_project/services/auth_service.dart';
import 'package:mobile_project/theme/app_theme.dart';
import 'package:mobile_project/widgets/greeting_section.dart';

void main() {
  final user = User(
    id: 1,
    name: 'Nisa Putri',
    email: 'nisa@example.com',
    kelas: 'XII-7 Informatika',
    active: true,
    createdAt: DateTime.utc(2025),
  );

  tearDown(() {
    AuthService.currentUser = null;
    AuthService.userNotifier.value = null;
  });

  testWidgets('greeting card shows the student name and class', (tester) async {
    AuthService.userNotifier.value = user;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: GreetingSection()),
      ),
    );

    expect(find.text('Halo, Nisa'), findsOneWidget);
    expect(find.text('Semangat belajar hari ini!'), findsOneWidget);
    expect(find.text('XII-7 Informatika'), findsOneWidget);
  });

  testWidgets('profile page shows account logout in profile settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    AuthService.currentUser = user;
    AuthService.userNotifier.value = user;

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const ProfilePage()),
    );

    expect(find.text('Nisa Putri'), findsNWidgets(2));
    expect(find.text('nisa@example.com'), findsNWidgets(2));
    expect(find.text('Keluar dari Akun'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
