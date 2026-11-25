import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Kartu tips coding untuk pemula di bagian bawah HomePage.
class TipsCard extends StatelessWidget {
  const TipsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.amber50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.amber200),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.amber200.withOpacity(0.7),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lightbulb_outline, color: AppColors.amber800, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Selalu periksa sepasang tag buka-tutup dan tanda kurung agar tidak terjadi error sintaks.',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.amber900,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
