import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/config/app_config.dart';
import 'package:mobile_project/services/reader_service.dart';

void main() {
  final apiUri = Uri.parse(AppConfig.baseUrl);

  test('resolves API paths without duplicating the api prefix', () {
    expect(
      ReaderService.resolveUri('/student/auth/me').toString(),
      '${AppConfig.baseUrl}/student/auth/me',
    );
    expect(
      ReaderService.resolveUri('/api/guru/auth/login').toString(),
      '${apiUri.origin}/api/guru/auth/login',
    );
  });

  test('keeps absolute server attachment URLs unchanged', () {
    final attachmentUrl = apiUri.resolve('/storage/materi/file.pdf').toString();

    expect(ReaderService.resolveUri(attachmentUrl).toString(), attachmentUrl);
  });
}
