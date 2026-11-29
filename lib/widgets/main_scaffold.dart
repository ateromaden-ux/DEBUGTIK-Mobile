import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'app_bottom_nav.dart';
import 'app_header.dart';

/// Scaffold utama yang dipakai SEMUA halaman.
///
/// Fitur UX Modern:
/// Header otomatis beranimasi menyusut/sembunyi saat pengguna scroll ke bawah
/// agar area baca modul & kuis lebih luas, dan muncul kembali secara halus
/// saat pengguna scroll ke atas atau kembali mentok ke puncak layar.
class MainScaffold extends StatefulWidget {
  final Widget body;
  final int currentIndex;
  final String headerTitle;
  final String headerSubtitle;
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;

  const MainScaffold({
    super.key,
    required this.body,
    required this.currentIndex,
    this.headerTitle = 'DebugTIK',
    this.headerSubtitle = 'Modul Pembelajaran',
    this.floatingActionButton,
    this.onRefresh,
  });

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  bool _showHeader = true;
  double _lastOffset = 0;

  bool _handleScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    final currentOffset = notification.metrics.pixels;

    // Saat scroll mentok ke paling atas (<= 15px), selalu tampilkan header
    if (currentOffset <= 15) {
      if (!_showHeader) {
        setState(() => _showHeader = true);
      }
      _lastOffset = currentOffset;
      return false;
    }

    // Deteksi arah gesture scroll pengguna
    if (notification is UserScrollNotification) {
      if (notification.direction == ScrollDirection.reverse) {
        // Scroll ke bawah -> sembunyikan header jika sudah lewat threshold
        if (_showHeader && currentOffset > 30) {
          setState(() => _showHeader = false);
        }
      } else if (notification.direction == ScrollDirection.forward) {
        // Scroll ke atas -> tampilkan header kembali
        if (!_showHeader) {
          setState(() => _showHeader = true);
        }
      }
    } else if (notification is ScrollUpdateNotification) {
      final delta = currentOffset - _lastOffset;
      // Scroll cepat ke bawah
      if (delta > 8 && currentOffset > 30 && _showHeader) {
        setState(() => _showHeader = false);
      }
      // Scroll ke atas
      else if (delta < -8 && !_showHeader) {
        setState(() => _showHeader = true);
      }
    }

    _lastOffset = currentOffset;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final navHeight = 80.0 + bottomPadding + 2.0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // Render nav di Stack body — di atas platform view (InAppWebView/iframe)
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Konten utama + header
            Column(
              children: [
                AnimatedCrossFade(
                  firstChild: AppHeader(
                    title: widget.headerTitle,
                    subtitle: widget.headerSubtitle,
                  ),
                  secondChild: const SizedBox(
                    width: double.infinity,
                    height: 0,
                  ),
                  crossFadeState: _showHeader
                      ? CrossFadeState.showFirst
                      : CrossFadeState.showSecond,
                  duration: const Duration(milliseconds: 250),
                ),
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _handleScroll,
                    child: widget.onRefresh == null
                        ? widget.body
                        : RefreshIndicator(
                            onRefresh: widget.onRefresh!,
                            child: widget.body,
                          ),
                  ),
                ),
                // Spacer agar konten tidak tertutup nav
                SizedBox(height: navHeight),
              ],
            ),
            // Bottom nav di-Stack di ATAS konten → menang dari platform view
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppBottomNav(currentIndex: widget.currentIndex),
            ),
            // FAB (jika ada)
            if (widget.floatingActionButton != null)
              Positioned(
                right: 16,
                bottom: navHeight + 8,
                child: widget.floatingActionButton!,
              ),
          ],
        ),
      ),
    );
  }
}
