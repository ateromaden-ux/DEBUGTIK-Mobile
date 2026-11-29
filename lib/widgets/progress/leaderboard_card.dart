import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Widget LeaderboardCard: menampilkan peringkat siswa berdasarkan rata-rata nilai kuis.
class LeaderboardCard extends StatelessWidget {
  final List<Map<String, dynamic>> leaderboard;
  final int? myRank;
  final bool isLoading;
  final VoidCallback? onTap;

  const LeaderboardCard({
    super.key,
    required this.leaderboard,
    this.myRank,
    this.isLoading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final visibleEntries = leaderboard.take(10).toList();
    final canViewAll = !isLoading && leaderboard.isNotEmpty && onTap != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ───────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFF4B942),
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Leaderboard Kuis',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const Spacer(),
                  if (myRank != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Kamu #$myRank',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const Divider(height: 1, thickness: 1, color: Color(0xFFF0F0F5)),

            // ── Body ─────────────────────────────────────────────────────────
            if (isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (leaderboard.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Belum ada data nilai kuis.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visibleEntries.length,
                separatorBuilder: (_, _) => const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Color(0xFFF0F0F5),
                ),
                itemBuilder: (context, index) {
                  final item = visibleEntries[index];
                  final rank = item['rank'] as int? ?? (index + 1);
                  final isMe = item['is_me'] == true;
                  final avgNilai = (item['avg_nilai'] as num?)?.toDouble() ?? 0;
                  final kuisCount = item['kuis_count'] as int? ?? 0;
                  final name = item['name'] as String? ?? '—';
                  final kelas = item['kelas'] as String? ?? '—';

                  return LeaderboardRow(
                    rank: rank,
                    name: name,
                    kelas: kelas,
                    avgNilai: avgNilai,
                    kuisCount: kuisCount,
                    isMe: isMe,
                  );
                },
              ),

            if (canViewAll)
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: onTap,
                  style: TextButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Lihat semua peringkat'),
                ),
              )
            else
              const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class LeaderboardRow extends StatelessWidget {
  final int rank;
  final String name;
  final String kelas;
  final double avgNilai;
  final int kuisCount;
  final bool isMe;

  const LeaderboardRow({
    super.key,
    required this.rank,
    required this.name,
    required this.kelas,
    required this.avgNilai,
    required this.kuisCount,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color rowBg = isMe
        ? (isDark
              ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
              : const Color(0xFFE8F4FF))
        : Colors.transparent;

    Widget rankWidget;
    if (rank == 1) {
      rankWidget = const Text('🥇', style: TextStyle(fontSize: 20));
    } else if (rank == 2) {
      rankWidget = const Text('🥈', style: TextStyle(fontSize: 20));
    } else if (rank == 3) {
      rankWidget = const Text('🥉', style: TextStyle(fontSize: 20));
    } else {
      rankWidget = SizedBox(
        width: 28,
        child: Text(
          '#$rank',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.slate400 : const Color(0xFF8E8E9A),
          ),
        ),
      );
    }

    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final avatarColor = isMe
        ? (isDark ? const Color(0xFF60A5FA) : const Color(0xFF1565C0))
        : _colorFromName(name);

    return Container(
      color: rowBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Rank
          SizedBox(width: 32, child: Center(child: rankWidget)),
          const SizedBox(width: 10),

          // Avatar
          CircleAvatar(
            radius: 18,
            backgroundColor: avatarColor.withValues(alpha: 0.15),
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: avatarColor,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Name & class
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isMe ? FontWeight.w700 : FontWeight.w500,
                    color: isMe
                        ? (isDark
                              ? const Color(0xFF93C5FD)
                              : const Color(0xFF1565C0))
                        : AppColors.textPrimary(context),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$kelas • $kuisCount kuis',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),

          // Avg score badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _scoreColor(avgNilai).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              avgNilai.toStringAsFixed(1),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _scoreColor(avgNilai),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _scoreColor(double score) {
    if (score >= 85) return const Color(0xFF27AE60);
    if (score >= 70) return const Color(0xFF2980B9);
    if (score >= 50) return const Color(0xFFF39C12);
    return const Color(0xFFE74C3C);
  }

  Color _colorFromName(String name) {
    const colors = [
      Color(0xFF1ABC9C),
      Color(0xFF3498DB),
      Color(0xFF9B59B6),
      Color(0xFFE67E22),
      Color(0xFF27AE60),
      Color(0xFFE74C3C),
      Color(0xFF16A085),
      Color(0xFF8E44AD),
    ];
    if (name.isEmpty) return colors[0];
    return colors[name.codeUnitAt(0) % colors.length];
  }
}
