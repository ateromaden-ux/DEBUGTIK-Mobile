import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Skeleton loading ditampilkan saat PDF sedang diunduh/diproses.
/// Menampilkan animasi shimmer + progress bar unduhan.
class ReaderSkeletonLoading extends StatefulWidget {
  /// 0.0–1.0, dipakai untuk progress bar unduhan.
  final double downloadPercent;

  const ReaderSkeletonLoading({super.key, required this.downloadPercent});

  @override
  State<ReaderSkeletonLoading> createState() => _ReaderSkeletonLoadingState();
}

class _ReaderSkeletonLoadingState extends State<ReaderSkeletonLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _shimmer, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final shimmerAlpha = (0.06 + _anim.value * 0.1).clamp(0.0, 1.0);
        return Container(
          color: AppColors.readerBg,
          child: Column(
            children: [
              // Simulasi header kosong
              _headerSkeleton(shimmerAlpha),
              // Progress bar unduhan
              _downloadBar(),
              const SizedBox(height: 20),
              // Simulasi kartu halaman PDF
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: _pageSkeleton(shimmerAlpha),
                ),
              ),
              const SizedBox(height: 100),
            ],
          ),
        );
      },
    );
  }

  Widget _headerSkeleton(double alpha) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: Colors.white,
      child: Row(
        children: [
          _box(44, 44, radius: 14, alpha: alpha),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _box(80, 10, radius: 6, alpha: alpha),
                const SizedBox(height: 6),
                _box(160, 14, radius: 6, alpha: alpha),
              ],
            ),
          ),
          _box(44, 44, radius: 14, alpha: alpha),
        ],
      ),
    );
  }

  Widget _downloadBar() {
    final pct = widget.downloadPercent;
    return Column(
      children: [
        ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: pct > 0 ? pct.clamp(0.0, 1.0) : null,
            child: LinearProgressIndicator(
              value: pct > 0 ? pct : null,
              minHeight: 4,
              backgroundColor: AppColors.readerBorder,
              valueColor: const AlwaysStoppedAnimation(AppColors.readerAccent),
            ),
          ),
        ),
        if (pct > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 16),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${(pct * 100).toInt()}% dimuat',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.readerAccent,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _pageSkeleton(double alpha) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.readerBorder),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withValues(alpha: 0.08),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Simulasi logo/gambar di halaman
          Center(
            child: _box(80, 80, radius: 12, alpha: alpha + 0.04,
                color: AppColors.readerHighlight),
          ),
          const SizedBox(height: 20),
          // Baris teks palsu
          for (int i = 0; i < 6; i++) ...[
            _box(double.infinity, 10, radius: 5, alpha: alpha),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          _box(200, 10, radius: 5, alpha: alpha),
          const SizedBox(height: 20),
          // Blok gambar besar
          _box(double.infinity, 120, radius: 10, alpha: alpha + 0.02,
              color: AppColors.readerHighlight),
          const SizedBox(height: 20),
          for (int i = 0; i < 4; i++) ...[
            _box(double.infinity, 10, radius: 5, alpha: alpha),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _box(
    double w,
    double h, {
    required double radius,
    required double alpha,
    Color? color,
  }) {
    return Container(
      width: w == double.infinity ? null : w,
      height: h,
      decoration: BoxDecoration(
        color: (color ?? AppColors.readerAccent).withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
