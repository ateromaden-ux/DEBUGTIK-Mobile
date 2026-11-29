import 'package:flutter/material.dart';

import '../models/materi_attachment.dart';
import 'materi_attachment_viewer_page.dart';
import 'reader_page.dart';

Future<void> openMateriAttachment(
  BuildContext context, {
  required int materiId,
  required String materiTitle,
  String headerSubtitle = '',
  required MateriAttachment initialAttachment,
  required List<MateriAttachment> attachments,
}) async {
  if (initialAttachment.isPdf) {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          materiId: materiId,
          materiTitle: materiTitle,
          headerSubtitle: headerSubtitle,
          initialAttachment: initialAttachment,
          attachments: attachments
              .where((attachment) => attachment.isPdf)
              .toList(),
        ),
      ),
    );
    return;
  }

  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => MateriAttachmentViewerPage(
        materiId: materiId,
        materiTitle: materiTitle,
        attachment: initialAttachment,
      ),
    ),
  );
}
