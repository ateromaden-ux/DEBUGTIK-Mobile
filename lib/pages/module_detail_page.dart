import 'package:flutter/material.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:open_filex/open_filex.dart';

import '../models/learning_module.dart';
import '../models/materi_attachment.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/reader_service.dart';
import '../theme/app_colors.dart';
import 'open_materi_attachment.dart';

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
            .where((att) => att.isViewable)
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

  void _openAttachment(MateriAttachment attachment) {
    openMateriAttachment(
      context,
      materiId: widget.module.id,
      materiTitle: widget.module.title,
      headerSubtitle: '${widget.module.code} · ${widget.module.categoryLabel}',
      initialAttachment: attachment,
      attachments: _attachments,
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

      final downloadEndpoint = att.downloadEndpoint ??
          '/api/materi/${widget.module.id}/attachments/${att.id}/download';
      final file = att.isPdf
          ? await ReaderService.prepareDownloadFile(
              materiId: widget.module.id,
              attachmentId: att.id,
              downloadEndpoint: downloadEndpoint,
              filename: att.namaFile,
            )
          : await ReaderService.prepareAttachmentDownloadFile(
              endpoint: downloadEndpoint,
              filename: att.namaFile,
              attachmentId: att.id,
            );

      final params = SaveFileDialogParams(sourceFilePath: file.path);
      final filePath = await FlutterFileDialog.saveFile(params: params);

      if (!mounted) return;

      if (filePath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('File tersimpan'),
            backgroundColor: Theme.of(context).colorScheme.tertiary,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Buka',
              textColor: Theme.of(context).colorScheme.onTertiary,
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        title: Text(widget.module.categoryLabel,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchDetail,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            // ── KARTU INFO MODUL ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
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
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.module.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── HEADER DAFTAR BACAAN ──
            Text(
              'Dokumen Materi',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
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
                    style: TextStyle(color: scheme.error, fontSize: 13),
                  ),
                ),
              )
            else if (_attachments.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.insert_drive_file_outlined,
                      size: 40,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Belum ada materi PDF, PNG/JPG, atau DOCX untuk modul ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._attachments.map((att) => _buildAttachmentCard(att)),

            // Tombol Mulai Baca Cepat jika hanya 1 attachment
            if (!_isLoading && _attachments.length == 1) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _openAttachment(_attachments.first),
                  icon: const Icon(Icons.chrome_reader_mode_outlined),
                  label: Text(
                    _attachments.first.isPdf
                        ? _attachments.first.sedangDibaca
                            ? 'Lanjutkan Baca (Hal. ${_attachments.first.progres?.halamanTerakhir})'
                            : _attachments.first.sudahDibaca
                                ? 'Baca Ulang Dokumen'
                                : 'Mulai Baca Modul'
                        : 'Buka Materi',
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

  Widget _buildAttachmentCard(MateriAttachment att) {
    final scheme = Theme.of(context).colorScheme;
    final progress = att.isPdf ? att.progres?.persentase ?? 0.0 : 0.0;
    final isDone = att.isPdf && att.sudahDibaca;
    final icon = att.isPdf
        ? Icons.picture_as_pdf_rounded
        : att.isImage
            ? Icons.image_outlined
            : Icons.description_outlined;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDone ? scheme.tertiary : scheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDone
                      ? scheme.tertiaryContainer
                      : scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: isDone ? scheme.tertiary : scheme.primary,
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
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      att.isPdf
                          ? '${att.ukuranLabel} • ${att.statusLabel}'
                          : '${att.ukuranLabel} • ${att.formatLabel}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDone
                            ? scheme.tertiary
                            : scheme.onSurfaceVariant,
                        fontWeight: isDone ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  att.bolehUnduh ? Icons.download_rounded : Icons.block_rounded,
                  color: att.bolehUnduh
                      ? scheme.onSurfaceVariant
                      : scheme.outline,
                  size: 20,
                ),
                tooltip: att.bolehUnduh
                    ? 'Unduh ${att.formatLabel}'
                    : 'Guru tidak mengizinkan unduhan',
                onPressed: att.bolehUnduh ? () => _downloadAttachment(att) : null,
              ),
            ],
          ),
          if (att.isPdf && progress > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: scheme.surfaceContainerHigh,
                color: isDone ? scheme.tertiary : scheme.primary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.primary,
                side: BorderSide(color: scheme.primary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => _openAttachment(att),
              icon: const Icon(Icons.book_outlined, size: 16),
              label: Text(
                att.isPdf
                    ? att.sedangDibaca
                        ? 'Lanjutkan (Hal. ${att.progres?.halamanTerakhir})'
                        : att.sudahDibaca
                            ? 'Baca Ulang'
                            : 'Baca Dokumen'
                    : 'Buka ${att.formatLabel}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
