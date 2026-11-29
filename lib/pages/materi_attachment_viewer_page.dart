import 'dart:typed_data';

import 'package:docx_to_markdown/docx_to_markdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../models/materi_attachment.dart';
import '../services/reader_service.dart';

class MateriAttachmentViewerPage extends StatefulWidget {
  final int materiId;
  final String materiTitle;
  final MateriAttachment attachment;

  const MateriAttachmentViewerPage({
    super.key,
    required this.materiId,
    required this.materiTitle,
    required this.attachment,
  });

  @override
  State<MateriAttachmentViewerPage> createState() =>
      _MateriAttachmentViewerPageState();
}

class _MateriAttachmentViewerPageState
    extends State<MateriAttachmentViewerPage> {
  late Future<Uint8List> _bytesFuture;
  late Future<String> _docxFuture;

  String get _viewEndpoint =>
      widget.attachment.viewEndpoint ??
      '/api/materi/${widget.materiId}/attachments/${widget.attachment.id}';

  @override
  void initState() {
    super.initState();
    _loadAttachment();
  }

  void _loadAttachment() {
    _bytesFuture = ReaderService.fetchAttachmentBytes(endpoint: _viewEndpoint);
    _docxFuture = widget.attachment.isDocx
        ? _bytesFuture.then((bytes) => DocxConverter(bytes).convert())
        : Future.value('');
  }

  void _retry() {
    setState(_loadAttachment);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        title: Text(
          widget.attachment.namaFile,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      body: widget.attachment.isImage ? _buildImage() : _buildDocx(),
    );
  }

  Widget _buildImage() {
    return FutureBuilder<Uint8List>(
      future: _bytesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return _buildError(snapshot.error);

        return InteractiveViewer(
          minScale: 0.5,
          maxScale: 4,
          child: Center(
            child: Image.memory(
              snapshot.data!,
              fit: BoxFit.contain,
              errorBuilder: (_, error, stackTrace) => _buildError(error),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDocx() {
    return FutureBuilder<String>(
      future: _docxFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return _buildError(snapshot.error);
        if (snapshot.data!.trim().isEmpty) {
          return const Center(
            child: Text(
              'Dokumen ini tidak memiliki teks yang dapat ditampilkan.',
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.materiTitle,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: MarkdownBody(
                data: snapshot.data!,
                selectable: true,
                imageBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildError(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insert_drive_file_outlined,
              size: 42,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Gagal membuka berkas: $error',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
