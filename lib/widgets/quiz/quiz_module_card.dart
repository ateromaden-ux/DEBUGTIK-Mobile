import 'package:flutter/material.dart';

import '../../models/quiz.dart';
import '../../theme/app_colors.dart';
import '../module_card.dart';

/// Kartu satu modul kuis dengan tampilan modern selaras dengan kartu modul:
/// - Variasi warna unik tiap kuis (Blue, Teal, Purple, Amber, Cyan, Emerald, Rose, Indigo)
/// - Ikon kuis solid di kiri atas
/// - Badge kode kuis + tombol panah solid di kanan atas
/// - Pola dot matrix di sudut kanan atas
/// - Info meta kuis (jumlah soal & KKM)
/// - Progress bar skor nilai jika sudah pernah dikerjakan
/// - Kotak "EVALUASI PEMAHAMAN" interaktif
/// - Footer dengan pill status (Lulus / Perlu Perbaikan / Siap Dikerjakan) dan tombol aksi
class QuizModuleCard extends StatelessWidget {
  final QuizModule module;
  final int? index;
  final VoidCallback onStart;
  final VoidCallback? onReview;
  final bool compact;

  const QuizModuleCard({
    super.key,
    required this.module,
    this.index,
    required this.onStart,
    this.onReview,
    this.compact = false,
  });

  ModuleCardTheme _getTheme() {
    final idx = index ?? (int.tryParse(module.materiId) ?? 0);
    return kCardThemes[idx.abs() % kCardThemes.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = _getTheme();
    final isCompleted = module.status == QuizStatus.completed;
    final isImprovement = module.status == QuizStatus.needsImprovement;
    final isNew = module.status == QuizStatus.newChallenge;
    final statusColor = isCompleted
        ? const Color(0xFF047857)
        : isImprovement
        ? const Color(0xFFB45309)
        : const Color(0xFFB91C1C);
    final statusBackground = isCompleted
        ? const Color(0xFFECFDF5)
        : isImprovement
        ? const Color(0xFFFFFBEB)
        : const Color(0xFFFEF2F2);
    final statusBorder = isCompleted
        ? const Color(0xFFA7F3D0)
        : isImprovement
        ? const Color(0xFFFDE68A)
        : const Color(0xFFFECACA);

    final codeLabel = module.idKuis.isNotEmpty
        ? module.idKuis
        : (module.materiId.isNotEmpty ? 'KUIS-${module.materiId}' : 'KUIS-TIK');

    if (compact) {
      return _buildCompactCard(
        context,
        theme: theme,
        isCompleted: isCompleted,
        isImprovement: isImprovement,
        isNew: isNew,
        statusColor: statusColor,
        statusBorder: statusBorder,
        codeLabel: codeLabel,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCompleted
              ? const Color(0xFFA7F3D0)
              : isNew
              ? statusBorder
              : (Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF334155)
                    : theme.borderColor),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // ── Dekorasi Dot Grid di sudut kanan atas ──
            Positioned(
              right: 10,
              top: 10,
              child: CustomPaint(
                size: const Size(64, 64),
                painter: DotGridPainter(
                  color: theme.dotColor.withValues(alpha: 0.35),
                ),
              ),
            ),

            // ── Konten Kartu ──
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onStart,
                splashColor: theme.primary.withValues(alpha: 0.08),
                highlightColor: theme.primary.withValues(alpha: 0.04),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header: Ikon Kuis Solid + Kode Badge + Tombol Panah Solid ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: theme.primary,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.primary.withValues(alpha: 0.28),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.quiz_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const Spacer(),

                          // Badge Kode Kuis
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: theme.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Text(
                              codeLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Tombol Panah Solid (↗)
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: theme.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.north_east_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // ── Judul Kuis ──
                      Text(
                        module.title,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(context),
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      // ── Info Meta Kuis (Jumlah Soal & KKM) ──
                      Row(
                        children: [
                          const Icon(
                            Icons.help_outline_rounded,
                            size: 14,
                            color: AppColors.slate400,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${module.totalQuestions} Soal • KKM ${module.kkmPercent}%',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary(context),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),

                      // ── Progress Nilai (Hanya jika sudah dikerjakan / ada skor) ──
                      if (!isNew && module.score != null) ...[
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Nilai: ${module.score}/100',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: isCompleted
                                    ? const Color(0xFF059669)
                                    : const Color(0xFFD97706),
                              ),
                            ),
                            Text(
                              isCompleted ? 'Lulus KKM' : 'Perlu Ditingkatkan',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isCompleted
                                    ? const Color(0xFF059669)
                                    : const Color(0xFFD97706),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (module.score! / 100.0).clamp(0.0, 1.0),
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isCompleted
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFF59E0B),
                            ),
                            minHeight: 6,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // ── Kotak "EVALUASI PEMAHAMAN" / Status Selesai ──
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? const Color(0xFFECFDF5)
                              : isNew
                              ? statusBackground
                              : theme.lightBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCompleted
                                ? const Color(0xFFA7F3D0)
                                : isNew
                                ? statusBorder
                                : theme.borderColor,
                            width: 1,
                          ),
                        ),
                        child: isCompleted
                            ? Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF10B981),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Kuis telah diselesaikan dengan nilai ${module.score}!',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF047857),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : isNew
                            ? Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 16,
                                    color: Color(0xFFB91C1C),
                                  ),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Belum dikerjakan. Mulai kuis untuk mendapatkan nilai.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFB91C1C),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.psychology_outlined,
                                            size: 14,
                                            color: theme.primary,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'EVALUASI PEMAHAMAN',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: theme.primary,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        'Target ${module.kkmPercent}%',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: theme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    module.topicNote ?? 'Jawab pertanyaan pilihan ganda untuk menguji pemahaman.',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.slate800,
                                      height: 1.3,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 14),

                      // ── Footer Row: Status Pill + Tombol Aksi ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Status Pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusBackground,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: statusBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isCompleted
                                      ? 'Lulus'
                                      : (isImprovement
                                            ? 'Perlu Perbaikan'
                                            : 'Belum dikerjakan'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Tombol Aksi "Mulai Kuis →" / "Ulangi →"
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isCompleted
                                    ? 'Ulangi'
                                    : (isImprovement
                                          ? 'Perbaiki'
                                          : 'Mulai Kuis'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: theme.primary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                                color: theme.primary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactCard(
    BuildContext context, {
    required ModuleCardTheme theme,
    required bool isCompleted,
    required bool isImprovement,
    required bool isNew,
    required Color statusColor,
    required Color statusBorder,
    required String codeLabel,
  }) {
    final statusLabel = isCompleted
        ? 'Lulus'
        : isImprovement
        ? 'Perlu diperbaiki'
        : 'Belum dikerjakan';
    final scoreColor = isCompleted ? AppColors.emerald500 : AppColors.amber500;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCompleted
              ? AppColors.emerald200
              : isNew
              ? statusBorder
              : (Theme.of(context).brightness == Brightness.dark
                    ? AppColors.slate700
                    : theme.borderColor),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.primary.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onStart,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: theme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.quiz_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        codeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 18,
                      color: theme.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  module.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textPrimary(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${module.totalQuestions} soal · KKM ${module.kkmPercent}%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary(context),
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                if (!isNew && module.score != null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Nilai ${module.score}/100',
                          style: TextStyle(
                            color: scoreColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.trending_up_rounded,
                        size: 15,
                        color: scoreColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (module.score! / 100).clamp(0, 1),
                      minHeight: 4,
                      backgroundColor: AppColors.slate200,
                      valueColor: AlwaysStoppedAnimation(scoreColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
