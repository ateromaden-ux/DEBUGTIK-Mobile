import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/progress/leaderboard_card.dart';

class LeaderboardPage extends StatefulWidget {
  final List<Map<String, dynamic>> initialLeaderboard;
  final int? initialMyRank;

  const LeaderboardPage({
    super.key,
    required this.initialLeaderboard,
    this.initialMyRank,
  });

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  late List<Map<String, dynamic>> _leaderboard;
  int? _myRank;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _leaderboard = List<Map<String, dynamic>>.of(widget.initialLeaderboard);
    _myRank = widget.initialMyRank;
    _fetchAllLeaderboard();
  }

  Future<void> _fetchAllLeaderboard() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final token = await AuthService.getToken();
      final response = await ApiService.get(
        '/student/auth/leaderboard?all=1',
        token: token,
      );
      if (response['success'] != true || response['data'] == null) {
        final message = response['message'];
        throw ApiException(
          statusCode: 0,
          message: message is String
              ? message
              : 'Gagal memuat semua peringkat.',
        );
      }

      final data = response['data'] as Map<String, dynamic>;
      final entries = data['leaderboard'] as List<dynamic>? ?? [];
      final leaderboard = entries
          .map((entry) => Map<String, dynamic>.from(entry as Map))
          .toList();
      final myRank = (data['my_rank'] as num?)?.toInt();

      if (!mounted) return;
      setState(() {
        _leaderboard = leaderboard;
        _myRank = myRank;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Tidak dapat memuat leaderboard. Coba lagi.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard Kuis')),
      body: Column(
        children: [
          if (_isLoading && _leaderboard.isNotEmpty)
            const LinearProgressIndicator(minHeight: 2),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: colorScheme.onErrorContainer),
                      ),
                    ),
                    TextButton(
                      onPressed: _fetchAllLeaderboard,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
          if (_myRank != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Text(
                    'Peringkat kamu',
                    style: TextStyle(
                      color: AppColors.textSecondary(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '#$_myRank',
                      style: TextStyle(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _leaderboard.isEmpty
                ? Center(
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Belum ada data nilai kuis.'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: _leaderboard.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 1,
                      indent: 16,
                      endIndent: 16,
                      color: colorScheme.outlineVariant,
                    ),
                    itemBuilder: (context, index) {
                      final item = _leaderboard[index];
                      return LeaderboardRow(
                        rank: (item['rank'] as num?)?.toInt() ?? index + 1,
                        name: item['name'] as String? ?? '—',
                        kelas: item['kelas'] as String? ?? '—',
                        avgNilai: (item['avg_nilai'] as num?)?.toDouble() ?? 0,
                        kuisCount: (item['kuis_count'] as num?)?.toInt() ?? 0,
                        isMe: item['is_me'] == true,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
