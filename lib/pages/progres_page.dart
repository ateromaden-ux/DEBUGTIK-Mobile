import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/main_scaffold.dart';
import '../widgets/progress/progress_stat_grid.dart';
import '../widgets/progress/student_profile_card.dart';
import '../widgets/progress/weekly_activity_card.dart';
import 'login_page.dart';

/// Halaman Progres (tab index 3).
class ProgresPage extends StatefulWidget {
  const ProgresPage({super.key});

  @override
  State<ProgresPage> createState() => _ProgresPageState();
}

class _ProgresPageState extends State<ProgresPage> {
  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar Akun?'),
        content: const Text('Kamu perlu login ulang untuk mengakses DebugTIK lagi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await AuthService.logout();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MainScaffold(
      currentIndex: 3,
      headerSubtitle: 'Progres Belajar',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const StudentProfileCard(),
          const SizedBox(height: 14),
          const ProgressStatGrid(),
          const SizedBox(height: 14),
          const WeeklyActivityCard(),
          const SizedBox(height: 20),
          Center(
            child: TextButton.icon(
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout, size: 18, color: Colors.red),
              label: const Text('Keluar Akun', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
