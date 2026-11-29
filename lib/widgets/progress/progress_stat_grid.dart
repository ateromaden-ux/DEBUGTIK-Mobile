import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// 3 kartu statistik pembelajaran ringkas:
/// 1. Modul Selesai (materi TIK)
/// 2. Kuis Tuntas (evaluasi kuis)
/// 3. Nilai Rerata Kuis
class ProgressStatGrid extends StatelessWidget {
  final int materiSelesai;
  final int totalMateri;
  final int kuisSelesai;
  final int totalKuis;
  final double nilaiRerata;

  const ProgressStatGrid({
    super.key,
    this.materiSelesai = 0,
    this.totalMateri = 0,
    this.kuisSelesai = 0,
    this.totalKuis = 0,
    this.nilaiRerata = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final modulValue = totalMateri > 0 ? '$materiSelesai/$totalMateri' : '$materiSelesai';
    final kuisValue = totalKuis > 0 ? '$kuisSelesai/$totalKuis' : '$kuisSelesai';
    final rerataValue = nilaiRerata > 0
        ? (nilaiRerata % 1 == 0 ? nilaiRerata.toInt().toString() : nilaiRerata.toStringAsFixed(1))
        : '0';

    return Row(
      children: [
        Expanded(
          child: _statCard(
            context,
            Icons.menu_book_rounded,
            modulValue,
            'Modul Selesai',
            'Materi TIK',
            AppColors.emerald700,
            AppColors.emerald50,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            context,
            Icons.quiz_rounded,
            kuisValue,
            'Kuis Tuntas',
            'Evaluasi Kuis',
            AppColors.sky600,
            AppColors.sky50,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            context,
            Icons.verified_rounded,
            rerataValue,
            'Nilai Rerata',
            'Hasil Kuis',
            const Color(0xFF4F46E5),
            const Color(0xFFEEF2FF),
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    String sub,
    Color color,
    Color bg,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        border: Border.all(color: AppColors.cardBorder(context)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: AppColors.textMuted(context)),
          ),
        ],
      ),
    );
  }
}
