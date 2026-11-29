import 'package:flutter/material.dart';

import '../models/learning_module.dart';
import '../theme/app_colors.dart';

/// Tema warna untuk masing-masing kartu modul agar setiap materi memiliki
/// kombinasi warna yang berbeda, fresh, dan selaras seperti di gambar referensi.
class ModuleCardTheme {
  final Color primary;
  final Color lightBg;
  final Color borderColor;
  final Color dotColor;

  const ModuleCardTheme({
    required this.primary,
    required this.lightBg,
    required this.borderColor,
    required this.dotColor,
  });
}

const List<ModuleCardTheme> kCardThemes = [
  // 1. Sky / Blue (Interpersonal Skill)
  ModuleCardTheme(
    primary: Color(0xFF0284C7),
    lightBg: Color(0xFFF0F9FF),
    borderColor: Color(0xFFBAE6FD),
    dotColor: Color(0xFF38BDF8),
  ),
  // 2. Teal / Cyan (Pengujian Perangkat Lunak)
  ModuleCardTheme(
    primary: Color(0xFF0D9488),
    lightBg: Color(0xFFF0FDFA),
    borderColor: Color(0xFF99F6E4),
    dotColor: Color(0xFF2DD4BF),
  ),
  // 3. Purple / Violet (Standarisasi Coding)
  ModuleCardTheme(
    primary: Color(0xFF7C3AED),
    lightBg: Color(0xFFF5F3FF),
    borderColor: Color(0xFFDDD6FE),
    dotColor: Color(0xFFA78BFA),
  ),
  // 4. Amber / Warm Gold (Statistika)
  ModuleCardTheme(
    primary: Color(0xFFD97706),
    lightBg: Color(0xFFFFFBEB),
    borderColor: Color(0xFFFDE68A),
    dotColor: Color(0xFFFBBF24),
  ),
  // 5. Deep Cyan / Cerulean (Workshop Pengembangan Website)
  ModuleCardTheme(
    primary: Color(0xFF0369A1),
    lightBg: Color(0xFFF0F9FF),
    borderColor: Color(0xFFBAE6FD),
    dotColor: Color(0xFF0EA5E9),
  ),
  // 6. Emerald / Mint Green (Workshop Mobile Application)
  ModuleCardTheme(
    primary: Color(0xFF059669),
    lightBg: Color(0xFFECFDF5),
    borderColor: Color(0xFFA7F3D0),
    dotColor: Color(0xFF34D399),
  ),
  // 7. Rose / Coral
  ModuleCardTheme(
    primary: Color(0xFFE11D48),
    lightBg: Color(0xFFFFF1F2),
    borderColor: Color(0xFFFECDD3),
    dotColor: Color(0xFFFB7185),
  ),
  // 8. Indigo
  ModuleCardTheme(
    primary: Color(0xFF4F46E5),
    lightBg: Color(0xFFEEF2FF),
    borderColor: Color(0xFFC7D2FE),
    dotColor: Color(0xFF818CF8),
  ),
];

/// Kartu modul pembelajaran modern:
/// - Setiap kartu memiliki variasi warna unik (Blue, Teal, Purple, Amber, Cyan, Emerald)
/// - Ikon buku solid di kiri atas
/// - Badge kode modul + tombol panah solid di kanan atas
/// - Pola dot matrix di sudut kanan atas
/// - Info kategori materi tanpa waktu
/// - Progres hanya ditampilkan jika > 0% (tidak ada 0% selesai)
/// - Tanpa teks "soal" atau "tanggungan" (karena modul adalah materi bacaan/dokumen)
/// - Footer dengan status belajar dan tombol "Buka →"
class ModuleCard extends StatelessWidget {
  final LearningModule module;
  final int? index;
  final VoidCallback? onTap;
  final bool compact;

  const ModuleCard({
    super.key,
    required this.module,
    this.index,
    this.onTap,
    this.compact = false,
  });

  ModuleCardTheme _getTheme() {
    final idx = index ?? module.id;
    return kCardThemes[idx.abs() % kCardThemes.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = _getTheme();
    final isDone = module.isCompleted || module.progressPercent >= 1.0;
    final hasProgress = module.progressPercent > 0 && !isDone;
    final percentInt = (module.progressPercent * 100).toInt().clamp(0, 100);

    // Ambil kode label yang bersih (misal TIF130801 / MAT-01 / MOD-01)
    final codeLabel = module.idMateri.isNotEmpty
        ? module.idMateri.replaceAll('id_materi: ', '').trim()
        : module.code;

    if (compact) {
      return _buildCompactCard(
        context,
        theme: theme,
        isDone: isDone,
        hasProgress: hasProgress,
        percentInt: percentInt,
        codeLabel: codeLabel,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDone
              ? const Color(0xFFA7F3D0)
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
                onTap: onTap,
                splashColor: theme.primary.withValues(alpha: 0.08),
                highlightColor: theme.primary.withValues(alpha: 0.04),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header: Ikon Solid + Kode Badge + Tombol Panah Solid ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Ikon buku dengan latar solid warna tema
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
                              Icons.menu_book_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const Spacer(),

                          // Badge Kode (misal TIF130801 / MAT-01)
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

                      // ── Judul Modul ──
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

                      // ── Info Meta Kategori (tanpa waktu / durasi) ──
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_stories_outlined,
                            size: 14,
                            color: AppColors.slate400,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            module.categoryLabel,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary(context),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),

                      // ── Bagian Progres (HANYA tampil jika > 0% atau sudah selesai) ──
                      if (hasProgress || isDone) ...[
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isDone ? '100% Selesai' : '$percentInt% Selesai',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isDone
                                    ? const Color(0xFF059669)
                                    : AppColors.textPrimary(context),
                              ),
                            ),
                            Text(
                              isDone ? 'Selesai' : 'Sedang Dipelajari',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.slate400,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Progress Bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: isDone ? 1.0 : module.progressPercent,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isDone ? const Color(0xFF10B981) : theme.primary,
                            ),
                            minHeight: 6,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // ── Kotak "Lanjutkan Belajar" / Status Materi ──
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isDone
                              ? const Color(0xFFECFDF5)
                              : theme.lightBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDone
                                ? const Color(0xFFA7F3D0)
                                : theme.borderColor,
                            width: 1,
                          ),
                        ),
                        child: isDone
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
                                  const Expanded(
                                    child: Text(
                                      'Materi modul telah selesai dipelajari.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF047857),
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
                                            hasProgress
                                                ? Icons.bookmark_outline_rounded
                                                : Icons.menu_book_outlined,
                                            size: 14,
                                            color: theme.primary,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            hasProgress
                                                ? 'LANJUTKAN BELAJAR'
                                                : 'MATERI BELAJAR',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: theme.primary,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    module.description.isNotEmpty
                                        ? module.description
                                        : 'Pelajari dokumen materi pada modul ini.',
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

                      // ── Footer Row: Status + Tombol "Buka →" (Tanpa tanggungan & tanpa soal) ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Pill status belajar.
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDone
                                  ? const Color(0xFFECFDF5)
                                  : (hasProgress
                                        ? theme.lightBg
                                        : const Color(0xFFF8FAFC)),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDone
                                    ? const Color(0xFFA7F3D0)
                                    : (hasProgress
                                          ? theme.borderColor
                                          : const Color(0xFFE2E8F0)),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? const Color(0xFF10B981)
                                        : (hasProgress
                                              ? theme.primary
                                              : AppColors.slate400),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isDone
                                      ? 'Selesai'
                                      : (hasProgress
                                            ? 'Sedang Dipelajari'
                                            : 'Belum dimulai'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDone
                                        ? const Color(0xFF047857)
                                        : (hasProgress
                                              ? theme.primary
                                              : AppColors.slate600),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Tombol Aksi "Buka →"
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Buka',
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
    required bool isDone,
    required bool hasProgress,
    required int percentInt,
    required String codeLabel,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = isDone
        ? AppColors.emerald700
        : hasProgress
        ? theme.primary
        : AppColors.textSecondary(context);
    final statusLabel = isDone
        ? 'Selesai'
        : hasProgress
        ? 'Sedang belajar'
        : 'Belum dimulai';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDone
              ? AppColors.emerald200
              : isDark
              ? AppColors.slate700
              : theme.borderColor,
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
          onTap: onTap,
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
                        Icons.menu_book_rounded,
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
                  module.categoryLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary(context),
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                if (isDone || hasProgress) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isDone ? '100% selesai' : '$percentInt% selesai',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: AppColors.emerald600,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: isDone ? 1 : module.progressPercent,
                      minHeight: 4,
                      backgroundColor: AppColors.slate200,
                      valueColor: AlwaysStoppedAnimation(
                        isDone ? AppColors.emerald500 : theme.primary,
                      ),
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

/// Painter untuk pola dot matrix di sudut kanan atas kartu.
class DotGridPainter extends CustomPainter {
  final Color color;

  const DotGridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const rows = 5;
    const cols = 5;
    final stepX = size.width / cols;
    final stepY = size.height / rows;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        // Efek gradasi alpha dot dari kanan atas ke tengah/kiri bawah
        final opacityFactor = ((c + 1) / cols) * ((rows - r) / rows);
        if (opacityFactor > 0.08) {
          paint.color = color.withValues(
            alpha: (color.a * opacityFactor).clamp(0.0, 1.0),
          );
          canvas.drawCircle(
            Offset(c * stepX + stepX / 2, r * stepY + stepY / 2),
            1.6,
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
}
