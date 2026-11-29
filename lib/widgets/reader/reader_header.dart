import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Header transparan untuk ReaderPage.
///
/// Layout:
///   [←]  [subtitle kecil / judul modul]  [⋯]
///
/// Tidak punya background berwarna — PDF terlihat di baliknya saat
/// header disembunyikan.  Bayangan lembut ditambahkan supaya teks
/// tetap terbaca di atas konten PDF.
class ReaderHeader extends StatelessWidget {
  /// Baris kecil di atas judul, contoh: "TIF110708 · Semester 1"
  final String subtitle;

  /// Judul modul utama, contoh: "Minggu 14 · Workshop Basis Data"
  final String title;

  /// Callback tombol kembali
  final VoidCallback onBack;

  /// Callback tombol menu "⋯" (bagikan, info modul)
  final VoidCallback onMenuTap;

  const ReaderHeader({
    super.key,
    required this.subtitle,
    required this.title,
    required this.onBack,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.only(
        top: topPad + 8,
        bottom: 10,
        left: 16,
        right: 16,
      ),
      decoration: BoxDecoration(
        // Gradien tipis dari putih ke transparan agar teks terbaca
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.97),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.72, 1.0],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── Tombol kembali ──────────────────────────────────────────────
          Semantics(
            label: 'Kembali',
            button: true,
            child: GestureDetector(
              onTap: onBack,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.readerBorder, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E293B).withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: AppColors.readerAccent,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // ── Subtitle + Judul ────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate600,
                    letterSpacing: 0.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.slate800,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // ── Tombol menu ⋯ ───────────────────────────────────────────────
          Semantics(
            label: 'Menu lainnya',
            button: true,
            child: GestureDetector(
              onTap: onMenuTap,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.readerBorder, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E293B).withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.more_horiz_rounded,
                  size: 22,
                  color: AppColors.slate700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar tipis (6 px) di bawah header yang menunjukkan persentase baca.
/// Dihitung dari halaman terjauh yang sudah dibuka terhadap total halaman.
class ReaderProgressBar extends StatelessWidget {
  /// 0.0 – 1.0
  final double progress;

  const ReaderProgressBar({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round().clamp(0, 100);

    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: AppColors.readerBorder,
                valueColor: const AlwaysStoppedAnimation(AppColors.readerAccent),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$pct% selesai',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.readerAccent,
            ),
          ),
        ],
      ),
    );
  }
}
