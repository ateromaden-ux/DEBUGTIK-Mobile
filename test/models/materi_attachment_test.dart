import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/materi_attachment.dart';

void main() {
  group('MateriAttachment.fromJson', () {
    test('recognizes image and DOCX attachments as viewable formats', () {
      final image = MateriAttachment.fromJson({
        'id': 1,
        'nama_file': 'diagram.png',
        'mime_type': 'image/png',
        'is_image': true,
        'is_pdf': false,
      });
      final docx = MateriAttachment.fromJson({
        'id': 2,
        'nama_file': 'panduan.docx',
        'mime_type': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'is_docx': true,
      });

      expect(image.isImage, isTrue);
      expect(image.isViewable, isTrue);
      expect(docx.isDocx, isTrue);
      expect(docx.isViewable, isTrue);
    });

    test('does not classify an unknown attachment as a PDF', () {
      final attachment = MateriAttachment.fromJson({
        'id': 3,
        'nama_file': 'slide.pptx',
        'mime_type': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      });

      expect(attachment.isPdf, isFalse);
      expect(attachment.isViewable, isFalse);
    });
  });
}
