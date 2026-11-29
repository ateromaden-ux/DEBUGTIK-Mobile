import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Toolbar melayang di bagian bawah layar.
///
/// Baris atas  : label "X / Y" + slider navigasi halaman.
/// Baris bawah : 5 tombol aksi (daftar halaman, cari, bookmark, mode baca, unduh).
class ReaderFloatingToolbar extends StatelessWidget {
  final int currentPage;
  final int totalPages;

  /// Dipanggil saat slider atau tombol navigasi mengubah halaman.
  final ValueChanged<int> onPageChanged;

  final bool isBookmarked;
  final bool canDownload;
  final bool isExporting;

  final VoidCallback onPageListTap;
  final VoidCallback onSearchTap;
  final VoidCallback onBookmarkTap;
  final VoidCallback onReadModeTap;
  final VoidCallback onDownloadTap;

  const ReaderFloatingToolbar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
    required this.isBookmarked,
    required this.canDownload,
    required this.isExporting,
    required this.onPageListTap,
    required this.onSearchTap,
    required this.onBookmarkTap,
    required this.onReadModeTap,
    required this.onDownloadTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + bottomPad),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.readerToolbarBg,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSliderRow(),
            const SizedBox(height: 6),
            _buildActionRow(),
          ],
        ),
      ),
    );
  }

  // ── Baris slider ──────────────────────────────────────────────────────────
  Widget _buildSliderRow() {
    // Guard: hindari divisi nol
    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final safeCurrent = currentPage.clamp(1, safeTotal);

    return Row(
      children: [
        // Label halaman
        SizedBox(
          width: 52,
          child: Text(
            '$safeCurrent / $safeTotal',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
          ),
        ),
        const SizedBox(width: 4),
        // Slider navigasi
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: Colors.white,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
              thumbColor: Colors.white,
              overlayColor: AppColors.readerAccent.withValues(alpha: 0.2),
              thumbShape: _BorderedThumbShape(borderColor: AppColors.readerAccent),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: safeCurrent.toDouble(),
              min: 1,
              max: safeTotal.toDouble(),
              divisions: safeTotal > 1 ? safeTotal - 1 : 1,
              onChanged: safeTotal > 1
                  ? (v) => onPageChanged(v.round())
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  // ── Baris tombol aksi ─────────────────────────────────────────────────────
  Widget _buildActionRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _ActionButton(
          icon: Icons.grid_view_rounded,
          label: 'Daftar halaman',
          onTap: onPageListTap,
        ),
        _ActionButton(
          icon: Icons.search_rounded,
          label: 'Cari teks',
          onTap: onSearchTap,
        ),
        _ActionButton(
          icon: isBookmarked
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          label: isBookmarked ? 'Hapus bookmark' : 'Tambah bookmark',
          onTap: onBookmarkTap,
          active: isBookmarked,
        ),
        _ActionButton(
          icon: Icons.wb_sunny_rounded,
          label: 'Mode baca',
          onTap: onReadModeTap,
        ),
        _ActionButton(
          icon: isExporting
              ? Icons.hourglass_top_rounded
              : (canDownload
                  ? Icons.download_rounded
                  : Icons.block_rounded),
          label: 'Unduh modul',
          onTap: (canDownload && !isExporting) ? onDownloadTap : null,
          loading: isExporting,
        ),
      ],
    );
  }
}

// ── Internal widgets ─────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final bool loading;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.active = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = onTap == null
        ? Colors.white.withValues(alpha: 0.25)
        : active
            ? AppColors.readerAccent.withValues(alpha: 1.0)
            : Colors.white.withValues(alpha: 0.85);

    return Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: loading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  )
                : Icon(icon, size: 22, color: effectiveColor),
          ),
        ),
      ),
    );
  }
}

/// Thumb slider dengan border berwarna aksen
class _BorderedThumbShape extends SliderComponentShape {
  final Color borderColor;

  const _BorderedThumbShape({required this.borderColor});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size(16, 16);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;

    // Lingkaran putih
    canvas.drawCircle(
      center,
      8,
      Paint()..color = Colors.white,
    );

    // Border berwarna aksen, 3 px
    canvas.drawCircle(
      center,
      8,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }
}
