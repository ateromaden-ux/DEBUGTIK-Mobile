import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/offline_cache_service.dart';
import '../widgets/main_scaffold.dart';
import '../widgets/progress/leaderboard_card.dart';
import '../widgets/progress/progress_stat_grid.dart';
import '../widgets/progress/student_profile_card.dart';
import '../widgets/progress/weekly_activity_card.dart';
import 'login_page.dart';

/// Halaman Progres (tab index 3).
/// Menampilkan profil siswa (tanpa level & SIS), statistik belajar,
/// dan aktivitas mingguan nyata yang tersinkronisasi.
class ProgresPage extends StatefulWidget {
  const ProgresPage({super.key});

  @override
  State<ProgresPage> createState() => _ProgresPageState();
}

class _ProgresPageState extends State<ProgresPage> {
  bool _isLoading = true;
  bool _isLeaderboardLoading = true;

  int _totalMateri = 0;
  int _materiSelesai = 0;
  int _totalKuis = 0;
  int _kuisSelesai = 0;
  double _nilaiRerata = 0.0;

  List<bool> _activeDays = const [false, false, false, false, false, false, false];
  int _activeCount = 0;
  int _totalTarget = 7;

  List<Map<String, dynamic>> _leaderboard = [];
  int? _myRank;

  @override
  void initState() {
    super.initState();
    _fetchProgresData();
    _fetchLeaderboard();
  }

  Future<void> _fetchProgresData() async {
    setState(() => _isLoading = true);

    try {
      final token = await AuthService.getToken();
      final res = await ApiService.get('/student/auth/progres-belajar', token: token);

      if (res['success'] == true && res['data'] != null) {
        final data = res['data'] as Map<String, dynamic>;
        await OfflineCacheService.cacheLearningProgress(data);

        final rawActiveDays = data['active_days'] as List<dynamic>? ?? [];
        final parsedDays = rawActiveDays.map((d) => d == true).toList();

        if (mounted) {
          setState(() {
            _totalMateri = (data['total_materi'] as num?)?.toInt() ?? 0;
            _materiSelesai = (data['materi_selesai'] as num?)?.toInt() ?? 0;
            _totalKuis = (data['total_kuis'] as num?)?.toInt() ?? 0;
            _kuisSelesai = (data['kuis_selesai'] as num?)?.toInt() ?? 0;
            _nilaiRerata = (data['nilai_rerata_kuis'] as num?)?.toDouble() ?? 0.0;
            _activeDays = parsedDays.length == 7 ? parsedDays : _activeDays;
            _activeCount = (data['active_count'] as num?)?.toInt() ?? 0;
            _totalTarget = (data['total_target'] as num?)?.toInt() ?? 7;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (_) {
      final cached = await OfflineCacheService.getCachedLearningProgress();
      if (mounted && cached != null) {
        setState(() {
          _totalMateri = (cached['total_materi'] as num?)?.toInt() ?? 0;
          _materiSelesai = (cached['materi_selesai'] as num?)?.toInt() ?? 0;
          _totalKuis = (cached['total_kuis'] as num?)?.toInt() ?? 0;
          _kuisSelesai = (cached['kuis_selesai'] as num?)?.toInt() ?? 0;
          _nilaiRerata =
              (cached['nilai_rerata_kuis'] as num?)?.toDouble() ?? 0.0;
          final rawActiveDays =
              cached['active_days'] as List<dynamic>? ?? [];
          final parsedDays = rawActiveDays.map((d) => d == true).toList();
          _activeDays =
              parsedDays.length == 7 ? parsedDays : _activeDays;
          _activeCount =
              (cached['active_count'] as num?)?.toInt() ?? 0;
          _totalTarget =
              (cached['total_target'] as num?)?.toInt() ?? 7;
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchLeaderboard() async {
    if (mounted) setState(() => _isLeaderboardLoading = true);
    try {
      final token = await AuthService.getToken();
      final res = await ApiService.get('/student/auth/leaderboard', token: token);
      if (res['success'] == true && res['data'] != null) {
        final data = res['data'] as Map<String, dynamic>;
        final rawList = data['leaderboard'] as List<dynamic>? ?? [];
        final parsed = rawList
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final rank = data['my_rank'] as int?;
        if (mounted) {
          setState(() {
            _leaderboard = parsed;
            _myRank = rank;
            _isLeaderboardLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLeaderboardLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLeaderboardLoading = false);
    }
  }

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
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _fetchProgresData(),
            _fetchLeaderboard(),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            const StudentProfileCard(),
            const SizedBox(height: 14),
            _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : ProgressStatGrid(
                    materiSelesai: _materiSelesai,
                    totalMateri: _totalMateri,
                    kuisSelesai: _kuisSelesai,
                    totalKuis: _totalKuis,
                    nilaiRerata: _nilaiRerata,
                  ),
            const SizedBox(height: 14),
            WeeklyActivityCard(
              activeDays: _activeDays,
              activeCount: _activeCount,
              totalTarget: _totalTarget,
            ),
            const SizedBox(height: 14),
            LeaderboardCard(
              leaderboard: _leaderboard,
              myRank: _myRank,
              isLoading: _isLeaderboardLoading,
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton.icon(
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout, size: 18, color: Colors.red),
                label: const Text(
                  'Keluar Akun',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
