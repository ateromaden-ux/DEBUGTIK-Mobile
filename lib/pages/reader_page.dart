import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../models/materi_attachment.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/reader_service.dart';
import '../services/offline_cache_service.dart';
import '../theme/app_colors.dart';
import '../widgets/reader/reader_bookmark_service.dart';
import '../widgets/reader/reader_header.dart';
import '../widgets/reader/reader_page_list_sheet.dart';
import '../widgets/reader/reader_read_mode_sheet.dart';
import '../widgets/reader/reader_skeleton.dart';
import '../widgets/reader/reader_toolbar.dart';
import 'login_page.dart';

export '../widgets/reader/reader_read_mode_sheet.dart' show ReaderThemeMode;

class ReaderPage extends StatefulWidget {
  final int materiId;
  final String materiTitle;

  /// Baris kecil di header, contoh: "TIF110708 · Semester 1".
  /// Jika kosong, header hanya menampilkan [materiTitle].
  final String headerSubtitle;

  final MateriAttachment initialAttachment;
  final List<MateriAttachment> attachments;

  const ReaderPage({
    super.key,
    required this.materiId,
    required this.materiTitle,
    this.headerSubtitle = '',
    required this.initialAttachment,
    required this.attachments,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late MateriAttachment _currentAttachment;
  final PdfViewerController _pdfController = PdfViewerController();

  // ── Loading / error ────────────────────────────────────────────────────────
  bool _isLoading = true;
  double _downloadPercent = 0.0;
  String? _errorMessage;
  Uint8List? _pdfBytes;
  bool _isRefreshingFile = false;
  int? _pageToRestoreAfterRefresh;

  // ── Navigasi ───────────────────────────────────────────────────────────────
  int _currentPage = 1;
  int _totalPages = 1;

  /// Halaman terjauh yang pernah dibuka (dipakai menghitung progres baca).
  int _furthestPage = 1;

  bool _isCompletedNotified = false;

  // ── UI controls visibility ─────────────────────────────────────────────────
  bool _controlsVisible = true;
  int _activeReaderPointers = 0;
  Offset? _readerPointerDownPosition;
  Duration? _readerPointerDownTime;

  // ── Tema & layout ──────────────────────────────────────────────────────────
  ReaderThemeMode _themeMode = ReaderThemeMode.light;
  bool _isHorizontalScroll = false;

  // ── Bookmark ───────────────────────────────────────────────────────────────
  Set<int> _bookmarkedPages = {};
  bool get _currentPageBookmarked =>
      _bookmarkedPages.contains(_currentPage);

  // ── Export ─────────────────────────────────────────────────────────────────
  bool _isExporting = false;

  // ── Search ─────────────────────────────────────────────────────────────────
  final PdfTextSearchResult _searchResult = PdfTextSearchResult();
  bool _searchBarVisible = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentAttachment = widget.initialAttachment;

    final savedPage = _currentAttachment.progres?.halamanTerakhir ?? 1;
    _currentPage = savedPage < 1 ? 1 : savedPage;
    _furthestPage = _currentPage;

    _loadPreferences();
    _restoreCachedProgress();
    _loadFile();
    _loadBookmarks();
  }

  Future<void> _restoreCachedProgress() async {
    final cached = await OfflineCacheService.getReadingProgress(
      materiId: widget.materiId,
      attachmentId: _currentAttachment.id,
    );
    if (cached == null || !mounted) return;
    final page = (cached['halaman_terakhir'] as num?)?.toInt() ?? 1;
    if (page < 1) return;
    setState(() {
      _currentPage = page;
      _furthestPage = page;
      _pageToRestoreAfterRefresh = page;
    });
  }

  @override
  void dispose() {
    if (_totalPages > 0) {
      ReaderService.saveProgressNow(
        materiId: widget.materiId,
        attachmentId: _currentAttachment.id,
        halamanTerakhir: _currentPage,
        totalHalaman: _totalPages,
      );
    }
    _pdfController.dispose();
    _searchResult.dispose();
    _searchController.dispose();
    ReaderService.dispose();
    super.dispose();
  }

  // ── Preferences ────────────────────────────────────────────────────────────

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    // Key 'reader_theme_mode' menyimpan index enum ReaderThemeMode
    // (0=light, 1=sepia, 2=dark) sesuai urutan di reader_read_mode_sheet.dart
    final modeIndex = (prefs.getInt('reader_theme_mode') ?? 0)
        .clamp(0, ReaderThemeMode.values.length - 1);
    final isHorizontal = prefs.getBool('reader_horizontal') ?? false;
    if (!mounted) return;
    setState(() {
      _themeMode = ReaderThemeMode.values[modeIndex];
      _isHorizontalScroll = isHorizontal;
    });
  }

  Future<void> _saveHorizontalPref(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reader_horizontal', val);
  }

  // ── Bookmark ───────────────────────────────────────────────────────────────

  Future<void> _loadBookmarks() async {
    final bm = await ReaderBookmarkService.getBookmarks(_currentAttachment.id);
    if (!mounted) return;
    setState(() => _bookmarkedPages = bm);
  }

  Future<void> _toggleBookmark() async {
    final added = await ReaderBookmarkService.toggle(
        _currentAttachment.id, _currentPage);
    if (!mounted) return;
    setState(() {
      if (added) {
        _bookmarkedPages.add(_currentPage);
      } else {
        _bookmarkedPages.remove(_currentPage);
      }
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added
                ? 'Bookmark ditambahkan di halaman $_currentPage'
                : 'Bookmark dihapus dari halaman $_currentPage',
          ),
          backgroundColor:
              added ? AppColors.readerAccent : AppColors.slate600,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // ── File loading (tidak diubah logikanya) ──────────────────────────────────

  Future<void> _loadFile({
    bool forceRefresh = false,
    int? pageToRestore,
  }) async {
    _isRefreshingFile = forceRefresh;
    _pageToRestoreAfterRefresh =
        forceRefresh ? pageToRestore ?? _currentPage : null;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _downloadPercent = 0.0;
      _pdfBytes = null;
    });

    try {
      final bytes = await ReaderService.fetchPdfBytes(
        attachmentId: _currentAttachment.id,
        pdfEndpoint: _currentAttachment.pdfEndpoint ??
            '/api/materi/${widget.materiId}/pdf/${_currentAttachment.id}',
        ukuran: _currentAttachment.ukuran,
        forceRefresh: forceRefresh,
        onProgress: (p) {
          if (mounted) setState(() => _downloadPercent = p);
        },
      );

      if (!mounted) return;
      setState(() {
        _pdfBytes = bytes;
        _isLoading = false;
      });

      final lastPage = forceRefresh
          ? pageToRestore ?? _currentPage
          : _currentAttachment.progres?.halamanTerakhir ?? 1;
      if (!forceRefresh && lastPage > 1 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Melanjutkan dari halaman $lastPage'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.readerAccent,
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await AuthService.logoutWithApi();
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
            (r) => false,
          );
        }
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Tidak dapat memuat PDF ($e). Pastikan internet atau server aktif.';
      });
    }
  }

  Future<void> _refreshReader() async {
    if (_isLoading || _isExporting || _pdfBytes == null) return;
    await _loadFile(forceRefresh: true, pageToRestore: _currentPage);
  }

  // ── Page navigation ────────────────────────────────────────────────────────

  void _onPageChanged(int page) {
    if (!mounted) return;
    setState(() {
      _currentPage = page;
      if (page > _furthestPage) _furthestPage = page;
    });

    ReaderService.saveProgressDebounced(
      materiId: widget.materiId,
      attachmentId: _currentAttachment.id,
      halamanTerakhir: page,
      totalHalaman: _totalPages,
    );

    if (page >= _totalPages && !_isCompletedNotified) {
      _isCompletedNotified = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Selesai dibaca! Progres tersimpan.'),
            ],
          ),
          backgroundColor: AppColors.emerald600,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _jumpToPage(int page) {
    final target = page.clamp(1, _totalPages);
    _pdfController.jumpToPage(target);
  }

  // ── Controls visibility ────────────────────────────────────────────────────

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
  }

  void _onReaderPointerDown(PointerDownEvent event) {
    _activeReaderPointers++;
    if (_activeReaderPointers == 1) {
      _readerPointerDownPosition = event.position;
      _readerPointerDownTime = event.timeStamp;
    } else {
      _readerPointerDownPosition = null;
      _readerPointerDownTime = null;
    }
  }

  void _onReaderPointerMove(PointerMoveEvent event) {
    final startPosition = _readerPointerDownPosition;
    if (event.kind != PointerDeviceKind.touch ||
        _activeReaderPointers != 1 ||
        startPosition == null ||
        _isLoading ||
        _isExporting ||
        _pdfBytes == null ||
        _pdfController.zoomLevel > 1 ||
        _pdfController.scrollOffset.dy > 1) {
      return;
    }

    if (event.position.dy - startPosition.dy >= 96) {
      _readerPointerDownPosition = null;
      _readerPointerDownTime = null;
      unawaited(_refreshReader());
    }
  }

  void _onReaderPointerUp(PointerUpEvent event) {
    final downPosition = _readerPointerDownPosition;
    final downTime = _readerPointerDownTime;
    final isTap = _activeReaderPointers == 1 &&
        downPosition != null &&
        downTime != null &&
        (event.position - downPosition).distance <= 12 &&
        event.timeStamp - downTime <= const Duration(milliseconds: 500);

    if (_activeReaderPointers > 0) _activeReaderPointers--;
    if (_activeReaderPointers == 0) {
      _readerPointerDownPosition = null;
      _readerPointerDownTime = null;
    }

    if (isTap) _toggleControls();
  }

  void _onReaderPointerCancel(PointerCancelEvent event) {
    _activeReaderPointers = 0;
    _readerPointerDownPosition = null;
    _readerPointerDownTime = null;
  }

  // ── Theme helpers ──────────────────────────────────────────────────────────

  Color get _screenBg {
    switch (_themeMode) {
      case ReaderThemeMode.dark:
        return AppColors.readerDarkBg;
      case ReaderThemeMode.sepia:
        return AppColors.readerSepiaBg;
      case ReaderThemeMode.light:
        return AppColors.readerBg;
    }
  }

  // ── Progress baca ──────────────────────────────────────────────────────────

  double get _readProgress {
    if (_totalPages <= 0) return 0.0;
    return (_furthestPage / _totalPages).clamp(0.0, 1.0);
  }

  // ── Download ───────────────────────────────────────────────────────────────

  Future<void> _handleDownload() async {
    if (!_currentAttachment.bolehUnduh) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Guru tidak mengizinkan unduhan untuk modul ini.'),
          backgroundColor: AppColors.rose500,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isExporting = true);

    try {
      final file = await ReaderService.prepareDownloadFile(
        materiId: widget.materiId,
        attachmentId: _currentAttachment.id,
        downloadEndpoint: _currentAttachment.downloadEndpoint ??
            '/api/materi/${widget.materiId}/pdf/${_currentAttachment.id}/download',
        filename: _currentAttachment.namaFile,
      );

      final params = SaveFileDialogParams(
        sourceFilePath: file.path,
        fileName: file.uri.pathSegments.last,
        mimeTypesFilter: const ['application/pdf'],
      );
      final filePath = await FlutterFileDialog.saveFile(params: params);

      if (!mounted) return;

      if (filePath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Dokumen berhasil disimpan'),
            backgroundColor: AppColors.emerald600,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Buka',
              textColor: Colors.white,
              onPressed: () => OpenFilex.open(filePath),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Penyimpanan dokumen dibatalkan.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await AuthService.logoutWithApi();
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
            (route) => false,
          );
        }
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(e.message),
              backgroundColor: AppColors.rose500),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal menyimpan: $e'),
              backgroundColor: AppColors.rose500),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // ── Share ────────────────────────────────────────────────────────��─────────

  Future<void> _handleShare() async {
    if (_pdfBytes == null) return;
    final tempDir = Directory.systemTemp;
    final file =
        File('${tempDir.path}/${_currentAttachment.namaFile}');
    await file.writeAsBytes(_pdfBytes!);
    await Share.shareXFiles(
      [XFile(file.path, name: _currentAttachment.namaFile)],
      text: 'Modul Pembelajaran: ${widget.materiTitle}',
    );
  }

  // ── Bottom sheets ──────────────────────────────────────────────────────────

  void _showMenuSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 18),
            const Text(
              'Opsi Lainnya',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.slate800,
              ),
            ),
            const SizedBox(height: 14),
            _menuTile(
              icon: Icons.visibility_off_rounded,
              label: 'Bersihkan Tampilan',
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _controlsVisible = false);
              },
            ),
            // Bagikan
            _menuTile(
              icon: Icons.share_outlined,
              label: 'Bagikan Dokumen',
              onTap: () {
                Navigator.pop(ctx);
                _handleShare();
              },
            ),
            // Ganti dokumen (hanya jika > 1 attachment)
            if (widget.attachments.length > 1)
              _menuTile(
                icon: Icons.list_alt_rounded,
                label: 'Ganti Dokumen',
                onTap: () {
                  Navigator.pop(ctx);
                  _showReadingList();
                },
              ),
            // Info modul
            _menuTile(
              icon: Icons.info_outline_rounded,
              label: 'Info Modul',
              onTap: () {
                Navigator.pop(ctx);
                _showModuleInfo();
              },
            ),
            // Arah scroll
            _menuTile(
              icon: _isHorizontalScroll
                  ? Icons.swap_vert_rounded
                  : Icons.swap_horiz_rounded,
              label: _isHorizontalScroll
                  ? 'Ganti ke Scroll Vertikal'
                  : 'Ganti ke Scroll Horizontal',
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _isHorizontalScroll = !_isHorizontalScroll);
                _saveHorizontalPref(_isHorizontalScroll);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.readerHighlight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: AppColors.readerAccent),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.slate800,
        ),
      ),
      onTap: onTap,
    );
  }

  void _showReadingList() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Daftar Bacaan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.slate800,
                  ),
                ),
                Text(
                  '${widget.attachments.length} Dokumen',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.slate500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.attachments.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: AppColors.readerBorder),
                itemBuilder: (_, index) {
                  final item = widget.attachments[index];
                  final isCurrent = item.id == _currentAttachment.id;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? AppColors.readerHighlight
                            : AppColors.slate100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.picture_as_pdf_outlined,
                        color: isCurrent
                            ? AppColors.readerAccent
                            : AppColors.slate500,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      item.namaFile,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isCurrent
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isCurrent
                            ? AppColors.readerAccent
                            : AppColors.slate800,
                      ),
                    ),
                    subtitle: Text(
                      '${item.ukuranLabel} • ${item.statusLabel}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.slate500),
                    ),
                    trailing: isCurrent
                        ? const Icon(Icons.check_rounded,
                            color: AppColors.readerAccent, size: 18)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      if (!isCurrent) {
                        ReaderService.saveProgressNow(
                          materiId: widget.materiId,
                          attachmentId: _currentAttachment.id,
                          halamanTerakhir: _currentPage,
                          totalHalaman: _totalPages,
                        );
                        setState(() {
                          _currentAttachment = item;
                          _currentPage =
                              item.progres?.halamanTerakhir ?? 1;
                          _furthestPage = _currentPage;
                          _isCompletedNotified = item.sudahDibaca;
                          _bookmarkedPages = {};
                        });
                        _loadFile();
                        _loadBookmarks();
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPageListSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ReaderPageListSheet(
        currentPage: _currentPage,
        totalPages: _totalPages,
        bookmarkedPages: _bookmarkedPages,
        onPageSelected: _jumpToPage,
      ),
    );
  }

  void _showReadModeSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => ReaderReadModeSheet(
        current: _themeMode,
        onModeChanged: (mode) {
          setState(() => _themeMode = mode);
        },
      ),
    );
  }

  void _showModuleInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Info Modul',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.slate800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Modul', widget.materiTitle),
            if (widget.headerSubtitle.isNotEmpty)
              _infoRow('Kode', widget.headerSubtitle),
            _infoRow('File', _currentAttachment.namaFile),
            _infoRow('Ukuran', _currentAttachment.ukuranLabel),
            _infoRow('Halaman', '$_totalPages halaman'),
            _infoRow('Progress',
                '${(_readProgress * 100).round()}% (hal. $_furthestPage)'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup',
                style: TextStyle(color: AppColors.readerAccent)),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate800),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleSearch() {
    setState(() {
      _searchBarVisible = !_searchBarVisible;
      if (!_searchBarVisible) {
        _searchController.clear();
        _searchResult.clear();
      }
    });
  }

  void _runSearch(String query) {
    if (query.trim().isEmpty) {
      _searchResult.clear();
      return;
    }
    _pdfController.searchText(query.trim());
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _screenBg,
      body: Stack(
        children: [
      
          Listener(
            onPointerDown: _onReaderPointerDown,
            onPointerMove: _onReaderPointerMove,
            onPointerUp: _onReaderPointerUp,
            onPointerCancel: _onReaderPointerCancel,
            child: _buildReaderBody(),
          ),
          
// ── Zona tap kiri (toggle controls) ──────────────────────────────────
Positioned(
  top: 0,
  bottom: 0,
  left: 0,
  width: 44,
  child: GestureDetector(
    onTap: _toggleControls,
    behavior: HitTestBehavior.translucent,
    child: const SizedBox.expand(),
  ),
),

// ── Zona tap kanan (toggle controls) ─────────────────────────────────
Positioned(
  top: 0,
  bottom: 0,
  right: 0,
  width: 44,
  child: GestureDetector(
    onTap: _toggleControls,
    behavior: HitTestBehavior.translucent,
    child: const SizedBox.expand(),
  ),
),

          // ── Header (slide atas) ────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 220),
              offset: _controlsVisible
                  ? Offset.zero
                  : const Offset(0, -1),
              curve: Curves.easeInOut,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 220),
                opacity: _controlsVisible ? 1.0 : 0.0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ReaderHeader(
                      subtitle: widget.headerSubtitle.isNotEmpty
                          ? widget.headerSubtitle
                          : widget.materiTitle,
                      title: widget.headerSubtitle.isNotEmpty
                          ? widget.materiTitle
                          : _currentAttachment.namaFile,
                      onBack: () => Navigator.pop(context),
                      onMenuTap: _showMenuSheet,
                    ),
                    // Progress bar hanya tampil setelah PDF dimuat
                    if (!_isLoading && _pdfBytes != null)
                      ReaderProgressBar(progress: _readProgress),
                    // Search bar (opsional)
                    if (_searchBarVisible) _buildSearchBar(),
                  ],
                ),
              ),
            ),
          ),

          // ── Floating toolbar (slide bawah) ─────────────────────────────
          if (!_isLoading && _pdfBytes != null && _errorMessage == null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 220),
                offset: _controlsVisible
                    ? Offset.zero
                    : const Offset(0, 1),
                curve: Curves.easeInOut,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: _controlsVisible ? 1.0 : 0.0,
                  child: ReaderFloatingToolbar(
                    currentPage: _currentPage,
                    totalPages: _totalPages,
                    onPageChanged: _jumpToPage,
                    isBookmarked: _currentPageBookmarked,
                    canDownload: _currentAttachment.bolehUnduh,
                    isExporting: _isExporting,
                    onPageListTap: _showPageListSheet,
                    onSearchTap: _toggleSearch,
                    onBookmarkTap: _toggleBookmark,
                    onReadModeTap: _showReadModeSheet,
                    onDownloadTap: _handleDownload,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Search bar widget ──────────────────────────────────────────────────────

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.readerBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Icon(Icons.search_rounded,
              color: AppColors.readerAccent, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              onSubmitted: _runSearch,
              onChanged: (v) {
                if (v.isEmpty) _searchResult.clear();
              },
              decoration: const InputDecoration(
                hintText: 'Cari teks dalam dokumen...',
                hintStyle: TextStyle(
                    fontSize: 13, color: AppColors.slate400),
                border: InputBorder.none,
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(vertical: 12),
              ),
              style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.slate800,
                  fontWeight: FontWeight.w500),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded,
                size: 18, color: AppColors.slate500),
            onPressed: _toggleSearch,
            tooltip: 'Tutup pencarian',
          ),
        ],
      ),
    );
  }

  // ── PDF viewer / skeleton / error ──────────────────────────────────────────

  Widget _buildReaderBody() {
    // Loading state → skeleton
    if (_isLoading) {
      return ReaderSkeletonLoading(downloadPercent: _downloadPercent);
    }

    // Error state
    if (_errorMessage != null || _pdfBytes == null) {
      return _buildErrorView();
    }

    // PDF viewer — kartu putih dengan margin horizontal 28
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: SfPdfViewer.memory(
        _pdfBytes!,
        key: ValueKey(
            'pdf_${_currentAttachment.id}_${_pdfBytes?.length}'),
        controller: _pdfController,
        scrollDirection: _isHorizontalScroll
            ? PdfScrollDirection.horizontal
            : PdfScrollDirection.vertical,
        pageLayoutMode: _isHorizontalScroll
            ? PdfPageLayoutMode.single
            : PdfPageLayoutMode.continuous,
        canShowScrollHead: false,
        canShowScrollStatus: false,
        // Margin horizontal pada setiap halaman diterapkan via
        // pageSpacing; kartu putih ditambahkan via pageDecoration
        pageSpacing: 12,
        onDocumentLoaded: (details) {
          setState(() {
            _totalPages = details.document.pages.count;
          });
          final target = (_isRefreshingFile
                  ? _pageToRestoreAfterRefresh ?? _currentPage
                  : _currentAttachment.progres?.halamanTerakhir ?? 1)
              .clamp(1, _totalPages);
          _isRefreshingFile = false;
          _pageToRestoreAfterRefresh = null;
          if (target > 1) _pdfController.jumpToPage(target);
        },
        onDocumentLoadFailed: (details) {
          if (!mounted) return;
          setState(() {
            _errorMessage =
                'Gagal menampilkan PDF: ${details.description}';
          });
        },
        onPageChanged: (details) {
          _onPageChanged(details.newPageNumber);
          
        },
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.rose500.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded,
                  size: 36, color: AppColors.rose500),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Gagal membuka PDF.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.slate700,
                  height: 1.5),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.readerAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
              ),
              onPressed: _loadFile,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba Lagi',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
