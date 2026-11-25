import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Kartu "Aktivitas Mingguan": grid 7 hari (Sen-Min) menunjukkan hari
/// mana siswa aktif belajar (membaca materi / modul atau mengerjakan kuis).
/// Bersih tanpa streak sesuai instruksi.
class WeeklyActivityCard extends StatelessWidget {
  final List<bool> activeDays; // panjang 7, Senin..Minggu
  final int activeCount;
  final int totalTarget;

  const WeeklyActivityCard({
    super.key,
    this.activeDays = const [false, false, false, false, false, false, false],
    this.activeCount = 0,
    this.totalTarget = 7,
  });

  static const _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.sky600),
                  const SizedBox(width: 8),
                  Text(
                    'Aktivitas Mingguan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.emerald50,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.emerald200),
                ),
                child: Text(
                  '$activeCount/$totalTarget Hari Aktif',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: AppColors.emerald700,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(7, (i) {
              final active = i < activeDays.length ? activeDays[i] : false;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    children: [
                      Text(
                        _dayLabels[i],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? AppColors.textPrimary(context) : AppColors.textMuted(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.emerald500
                              : (Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF334155)
                                  : AppColors.slate100),
                          borderRadius: BorderRadius.circular(8),
                          border: active ? null : Border.all(color: AppColors.cardBorder(context)),
                        ),
                        child: active
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                            : Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppColors.slate300,
                                  shape: BoxShape.circle,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
