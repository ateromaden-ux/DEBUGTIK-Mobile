import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Bottom sheet daftar halaman berupa grid thumbnail angka.
/// Karena Syncfusion tidak mengekspos thumbnail bitmap secara publik,
/// setiap sel menampilkan nomor halaman dalam kartu putih — identik
/// dengan perilaku kebanyakan e-reader mobile.
///
/// Halaman yang di-bookmark ditandai dengan dot aksen.
/// Halaman aktif ditandai dengan highlight dan border tebal.
class ReaderPageListSheet extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final Set<int> bookmarkedPages;

  /// Dipanggil dengan nomor halaman yang dipilih user.
  final ValueChanged<int> onPageSelected;

  const ReaderPageListSheet({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.bookmarkedPages,
    required this.onPageSelected,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      expand: false,
      builder: (ctx, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Handle + header ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.readerBorder,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Text(
                          'Daftar Halaman',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.slate800,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.readerHighlight,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '$totalPages hal.',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.readerAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ketuk nomor untuk melompat ke halaman tersebut.',
                      style: TextStyle(fontSize: 11, color: AppColors.slate500),
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: AppColors.readerBorder),
                  ],
                ),
              ),

              // ── Grid thumbnail ──────────────────────────────────────────
              Expanded(
                child: GridView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: totalPages,
                  itemBuilder: (_, index) {
                    final page = index + 1;
                    return _PageTile(
                      page: page,
                      isCurrent: page == currentPage,
                      isBookmarked: bookmarkedPages.contains(page),
                      onTap: () {
                        Navigator.pop(ctx);
                        onPageSelected(page);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PageTile extends StatelessWidget {
  final int page;
  final bool isCurrent;
  final bool isBookmarked;
  final VoidCallback onTap;

  const _PageTile({
    required this.page,
    required this.isCurrent,
    required this.isBookmarked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: isCurrent ? AppColors.readerHighlight : AppColors.slate50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCurrent ? AppColors.readerAccent : AppColors.readerBorder,
            width: isCurrent ? 2 : 1,
          ),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: AppColors.readerAccent.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Stack(
          children: [
            // Nomor halaman di tengah
            Center(
              child: Text(
                '$page',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isCurrent ? AppColors.readerAccent : AppColors.slate600,
                ),
              ),
            ),

            // Dot bookmark di pojok kanan atas
            if (isBookmarked)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.readerAccent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),

            // Label "Aktif" di bawah
            if (isCurrent)
              Positioned(
                bottom: 6,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    'Aktif',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.readerAccent.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
