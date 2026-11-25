import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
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
import '../theme/app_colors.dart';
import 'login_page.dart';

enum ReaderThemeMode { light, dark, sepia }

class ReaderPage extends StatefulWidget {
  final int materiId;
  final String materiTitle;
  final MateriAttachment initialAttachment;
  final List<MateriAttachment> attachments;

  const ReaderPage({
    super.key,
    required this.materiId,
    required this.materiTitle,
    required this.initialAttachment,
    required this.attachments,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late MateriAttachment _currentAttachment;
  final PdfViewerController _pdfController = PdfViewerController();

  bool _isLoading = true;
  double _downloadPercent = 0.0;
  String? _errorMessage;
  Uint8List? _pdfBytes;

  int _currentPage = 1;
  int _totalPages = 1;
  bool _controlsVisible = true;
  bool _isCompletedNotified = false;

  // Mode Tema & Tata Letak
  ReaderThemeMode _themeMode = ReaderThemeMode.light;
  bool _isHorizontalScroll = false;

  // Export / Unduh
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _currentAttachment = widget.initialAttachment;
    _currentPage = _currentAttachment.progres?.halamanTerakhir ?? 1;
    if (_currentPage < 1) _currentPage = 1;

    _loadPreferences();
    _loadFile();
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
    ReaderService.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final modeIndex = prefs.getInt('reader_theme_mode') ?? 0;
    final isHorizontal = prefs.getBool('reader_horizontal') ?? false;
    if (mounted) {
      setState(() {
        _themeMode = ReaderThemeMode.values[modeIndex.clamp(0, 2)];
        _isHorizontalScroll = isHorizontal;
      });
    }
  }

  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reader_theme_mode', _themeMode.index);
    await prefs.setBool('reader_horizontal', _isHorizontalScroll);
  }

  Future<void> _loadFile() async {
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
        onProgress: (p) {
          if (mounted) setState(() => _downloadPercent = p);
        },
      );

      if (!mounted) return;
      setState(() {
        _pdfBytes = bytes;
        _isLoading = false;
      });

      final lastPage = _currentAttachment.progres?.halamanTerakhir ?? 1;
      if (lastPage > 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Melanjutkan dari halaman $lastPage'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.primaryBlue,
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

  void _onPageChanged(int page) {
    if (!mounted) return;
    setState(() {
      _currentPage = page;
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

  void _toggleControls() {
    setState(() {
      _controlsVisible = !_controlsVisible;
    });
  }

  Color get _backgroundColor {
    switch (_themeMode) {
      case ReaderThemeMode.dark:
        return const Color(0xFF1E2228);
      case ReaderThemeMode.sepia:
        return const Color(0xFFFBF0D9);
      case ReaderThemeMode.light:
        return const Color(0xFF1E2228);
    }
  }

  Color get _textColor {
    return _themeMode == ReaderThemeMode.dark ? Colors.white : AppColors.slate900;
  }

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

      final params = SaveFileDialogParams(sourceFilePath: file.path);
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
              onPressed: () {
                OpenFilex.open(filePath);
              },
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.rose500),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: AppColors.rose500),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _handleShare() async {
    if (_pdfBytes != null) {
      final tempDir = Directory.systemTemp;
      final file = File('${tempDir.path}/${_currentAttachment.namaFile}');
      await file.writeAsBytes(_pdfBytes!);
      await Share.shareXFiles(
        [XFile(file.path, name: _currentAttachment.namaFile)],
        text: 'Modul Pembelajaran: ${widget.materiTitle}',
      );
    }
  }

  void _showReadingList() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.slate300,
                    borderRadius: BorderRadius.circular(4),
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
                      fontWeight: FontWeight.bold,
                      color: AppColors.slate900,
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
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = widget.attachments[index];
                    final isCurrent = item.id == _currentAttachment.id;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? AppColors.primaryBlue.withValues(alpha: 0.1)
                              : AppColors.slate100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.picture_as_pdf_outlined,
                          color: isCurrent ? AppColors.primaryBlue : AppColors.slate600,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        item.namaFile,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                          color: isCurrent ? AppColors.primaryBlue : AppColors.slate800,
                        ),
                      ),
                      subtitle: Text(
                        '${item.ukuranLabel} • ${item.statusLabel}',
                        style: const TextStyle(fontSize: 11, color: AppColors.slate500),
                      ),
                      trailing: isCurrent
                          ? const Icon(Icons.check, color: AppColors.primaryBlue, size: 18)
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
                            _currentPage = item.progres?.halamanTerakhir ?? 1;
                            _isCompletedNotified = item.sudahDibaca;
                          });
                          _loadFile();
                        }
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

  void _showSettingsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setSheetState) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.slate300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pengaturan Pembaca',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.slate900,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Tema Warna',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate600),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildThemeOption(
                      label: 'Terang',
                      color: AppColors.slate50,
                      textColor: AppColors.slate800,
                      selected: _themeMode == ReaderThemeMode.light,
                      onTap: () {
                        setState(() => _themeMode = ReaderThemeMode.light);
                        setSheetState(() {});
                        _savePreferences();
                      },
                    ),
                    const SizedBox(width: 10),
                    _buildThemeOption(
                      label: 'Sepia',
                      color: const Color(0xFFFBF0D9),
                      textColor: const Color(0xFF5F4B32),
                      selected: _themeMode == ReaderThemeMode.sepia,
                      onTap: () {
                        setState(() => _themeMode = ReaderThemeMode.sepia);
                        setSheetState(() {});
                        _savePreferences();
                      },
                    ),
                    const SizedBox(width: 10),
                    _buildThemeOption(
                      label: 'Gelap',
                      color: const Color(0xFF1E293B),
                      textColor: Colors.white,
                      selected: _themeMode == ReaderThemeMode.dark,
                      onTap: () {
                        setState(() => _themeMode = ReaderThemeMode.dark);
                        setSheetState(() {});
                        _savePreferences();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Arah Geser Horizontal',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate800),
                  ),
                  subtitle: const Text(
                    'Geser ke samping bukan scroll vertikal',
                    style: TextStyle(fontSize: 11, color: AppColors.slate500),
                  ),
                  value: _isHorizontalScroll,
                  activeThumbColor: AppColors.primaryBlue,
                  onChanged: (val) {
                    setState(() => _isHorizontalScroll = val);
                    setSheetState(() {});
                    _savePreferences();
                  },
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _buildThemeOption({
    required String label,
    required Color color,
    required Color textColor,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primaryBlue : AppColors.slate300,
              width: selected ? 2 : 1,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showJumpToPageDialog() {
    final controller = TextEditingController(text: '$_currentPage');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lompat ke Halaman', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: '1 - $_totalPages',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue),
            onPressed: () {
              final page = int.tryParse(controller.text);
              if (page != null && page >= 1 && page <= _totalPages) {
                _pdfController.jumpToPage(page);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Buka', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Stack(
        children: [
          GestureDetector(
            onTap: _toggleControls,
            behavior: HitTestBehavior.translucent,
            child: _buildReaderBody(),
          ),

          // Top App Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 250),
              offset: _controlsVisible ? Offset.zero : const Offset(0, -1),
              curve: Curves.easeInOut,
              child: _buildSlimAppBar(),
            ),
          ),

          // Docked Bottom Controls matching Image 2
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 250),
              offset: _controlsVisible ? Offset.zero : const Offset(0, 1),
              curve: Curves.easeInOut,
              child: _buildBottomControls(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlimAppBar() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 6,
        bottom: 10,
        left: 8,
        right: 12,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF1E6E8C),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.materiTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (widget.attachments.length > 1)
                  Text(
                    _currentAttachment.namaFile,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
              ],
            ),
          ),
          if (widget.attachments.length > 1)
            IconButton(
              icon: const Icon(Icons.list_alt_rounded, size: 20, color: Colors.white),
              tooltip: 'Daftar Bacaan',
              onPressed: _showReadingList,
            ),
          IconButton(
            icon: const Icon(Icons.tune_rounded, size: 20, color: Colors.white),
            tooltip: 'Pengaturan',
            onPressed: _showSettingsSheet,
          ),
          if (_currentAttachment.bolehUnduh)
            IconButton(
              icon: _isExporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.download_rounded, size: 20, color: Colors.white),
              tooltip: 'Unduh Dokumen',
              onPressed: _isExporting ? null : _handleDownload,
            ),
          IconButton(
            icon: const Icon(Icons.share_outlined, size: 20, color: Colors.white),
            tooltip: 'Bagikan',
            onPressed: _handleShare,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    if (_isLoading || _errorMessage != null || _pdfBytes == null) {
      return const SizedBox.shrink();
    }

    final isDark = _themeMode == ReaderThemeMode.dark;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 8,
        left: 20,
        right: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle pill seperti pada Gambar 2
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                iconSize: 24,
                color: _currentPage > 1
                    ? (isDark ? Colors.white : const Color(0xFF1E293B))
                    : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                onPressed: _currentPage > 1 ? () => _pdfController.previousPage() : null,
              ),
              InkWell(
                onTap: _showJumpToPageDialog,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'Halaman $_currentPage / $_totalPages',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward),
                iconSize: 24,
                color: _currentPage < _totalPages
                    ? (isDark ? Colors.white : const Color(0xFF1E293B))
                    : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                onPressed: _currentPage < _totalPages ? () => _pdfController.nextPage() : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReaderBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.picture_as_pdf, color: AppColors.primaryBlue, size: 36),
            ),
            const SizedBox(height: 16),
            Text(
              'Memuat Dokumen (${(_downloadPercent * 100).toInt()}%)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _textColor,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 140,
              child: LinearProgressIndicator(
                value: _downloadPercent > 0 ? _downloadPercent : null,
                backgroundColor: AppColors.slate200,
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null || _pdfBytes == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.rose500),
              const SizedBox(height: 12),
              Text(
                _errorMessage ?? 'Gagal membuka PDF.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.slate700),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _loadFile,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return SfPdfViewer.memory(
      _pdfBytes!,
      key: ValueKey('pdf_${_currentAttachment.id}_${_pdfBytes?.length}'),
      controller: _pdfController,
      scrollDirection: _isHorizontalScroll
          ? PdfScrollDirection.horizontal
          : PdfScrollDirection.vertical,
      pageLayoutMode: _isHorizontalScroll
          ? PdfPageLayoutMode.single
          : PdfPageLayoutMode.continuous,
      canShowScrollHead: false,
      canShowScrollStatus: false,
      onDocumentLoaded: (details) {
        setState(() {
          _totalPages = details.document.pages.count;
        });
        final target = (_currentAttachment.progres?.halamanTerakhir ?? 1).clamp(1, _totalPages);
        if (target > 1) {
          _pdfController.jumpToPage(target);
        }
      },
      onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Gagal menampilkan PDF: ${details.description}';
        });
      },
      onPageChanged: (details) {
        _onPageChanged(details.newPageNumber);
      },
    );
  }
}
