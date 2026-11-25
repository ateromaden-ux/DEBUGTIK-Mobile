import 'package:flutter/material.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:open_filex/open_filex.dart';

import '../models/learning_module.dart';
import '../models/materi_attachment.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/reader_service.dart';
import '../theme/app_colors.dart';
import 'reader_page.dart';

class ModuleDetailPage extends StatefulWidget {
  final LearningModule module;

  const ModuleDetailPage({super.key, required this.module});

  @override
  State<ModuleDetailPage> createState() => _ModuleDetailPageState();
}

class _ModuleDetailPageState extends State<ModuleDetailPage> {
  bool _isLoading = true;
  String? _errorMessage;
  List<MateriAttachment> _attachments = [];

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await AuthService.getToken();
      final res = await ApiService.get('/materi/${widget.module.id}', token: token);
      final data = res['data'] as Map<String, dynamic>?;

      if (data != null) {
        final rawAttachments = data['attachments'] as List<dynamic>? ?? [];
        final parsed = rawAttachments
            .map((e) => MateriAttachment.fromJson(e as Map<String, dynamic>))
            .where((att) => att.isPdf)
            .toList();

        if (mounted) {
          setState(() {
            _attachments = parsed;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal memuat rincian modul: $e';
        });
      }
    }
  }

  void _openReader(MateriAttachment attachment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          materiId: widget.module.id,
          materiTitle: widget.module.title,
          initialAttachment: attachment,
          attachments: _attachments,
        ),
      ),
    ).then((_) {
      // Refresh detail saat kembali dari reader
      _fetchDetail();
    });
  }

  Future<void> _downloadAttachment(MateriAttachment att) async {
    if (!att.bolehUnduh) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Guru tidak mengizinkan unduhan untuk file ini.'),
          backgroundColor: AppColors.rose500,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menyiapkan file...'),
          duration: Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );

      final file = await ReaderService.prepareDownloadFile(
        materiId: widget.module.id,
        attachmentId: att.id,
        downloadEndpoint: att.downloadEndpoint ??
            '/api/materi/${widget.module.id}/pdf/${att.id}/download',
        filename: att.namaFile,
      );

      final params = SaveFileDialogParams(sourceFilePath: file.path);
      final filePath = await FlutterFileDialog.saveFile(params: params);

      if (!mounted) return;

      if (filePath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('File tersimpan'),
            backgroundColor: AppColors.emerald600,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Buka',
              textColor: Colors.white,
              onPressed: () => OpenFilex.open(filePath),
            ),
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
          SnackBar(content: Text('Gagal unduh: $e'), backgroundColor: AppColors.rose500),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: Text(widget.module.categoryLabel,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchDetail,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── KARTU INFO MODUL ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 6,
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: widget.module.iconBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.module.code,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: widget.module.iconColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.module.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.slate900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.module.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.slate600,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── HEADER DAFTAR BACAAN ──
            const Text(
              'Dokumen Materi (PDF)',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.slate900,
              ),
            ),
            const SizedBox(height: 12),

            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_errorMessage != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.rose500, fontSize: 13),
                  ),
                ),
              )
            else if (_attachments.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.slate200),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.insert_drive_file_outlined, size: 40, color: AppColors.slate400),
                    SizedBox(height: 10),
                    Text(
                      'Guru belum mengunggah materi PDF untuk modul ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.slate500),
                    ),
                  ],
                ),
              )
            else
              ..._attachments.map((att) => _buildPdfCard(att)),

            // Tombol Mulai Baca Cepat jika hanya 1 attachment
            if (!_isLoading && _attachments.length == 1) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _openReader(_attachments.first),
                  icon: const Icon(Icons.chrome_reader_mode_outlined),
                  label: Text(
                    _attachments.first.sedangDibaca
                        ? 'Lanjutkan Baca (Hal. ${_attachments.first.progres?.halamanTerakhir})'
                        : _attachments.first.sudahDibaca
                            ? 'Baca Ulang Dokumen'
                            : 'Mulai Baca Modul',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPdfCard(MateriAttachment att) {
    final progress = att.progres?.persentase ?? 0.0;
    final isDone = att.sudahDibaca;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDone ? AppColors.emerald300 : AppColors.slate200,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDone ? AppColors.emerald50 : AppColors.sky50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.picture_as_pdf_rounded,
                  color: isDone ? AppColors.emerald600 : AppColors.primaryBlue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      att.namaFile,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.slate900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${att.ukuranLabel} • ${att.statusLabel}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDone ? AppColors.emerald600 : AppColors.slate500,
                        fontWeight: isDone ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  att.bolehUnduh ? Icons.download_rounded : Icons.block_rounded,
                  color: att.bolehUnduh ? AppColors.slate600 : AppColors.slate300,
                  size: 20,
                ),
                tooltip: att.bolehUnduh ? 'Unduh PDF' : 'Guru tidak mengizinkan unduhan',
                onPressed: att.bolehUnduh ? () => _downloadAttachment(att) : null,
              ),
            ],
          ),
          if (progress > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: AppColors.slate100,
                color: isDone ? AppColors.emerald500 : AppColors.primaryBlue,
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(color: AppColors.primaryBlue),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => _openReader(att),
              icon: const Icon(Icons.book_outlined, size: 16),
              label: Text(
                att.sedangDibaca
                    ? 'Lanjutkan (Hal. ${att.progres?.halamanTerakhir})'
                    : att.sudahDibaca
                        ? 'Baca Ulang'
                        : 'Baca Dokumen',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
