import 'api_service.dart';
import 'auth_service.dart';
import '../models/lab.dart';

/// Service untuk operasi Lab Praktik via API DebugTIK.
class LabService {
  LabService._();

  /// GET /api/lab/{materiId}
  /// Mengambil data lab praktik untuk materi tertentu.
  /// Lempar [ApiException] jika gagal — UI wajib menangani.
  static Future<LabSession> getLab(String materiId) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Token tidak ditemukan. Silakan login ulang.',
      );
    }

    final response = await ApiService.get('/lab/$materiId', token: token);

    if (response['success'] != true) {
      throw ApiException(
        statusCode: 400,
        message: response['message'] as String? ?? 'Gagal mengambil data lab.',
      );
    }

    return LabSession.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// POST /api/lab/{materiId}/submit
  /// Submit jawaban kode lab.
  /// Lempar [ApiException] jika gagal — jangan simpan/tampilkan sebagai sukses.
  static Future<LabSubmitResult> submitLab({
    required String materiId,
    required String kode,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Token tidak ditemukan. Silakan login ulang.',
      );
    }

    final response = await ApiService.post(
      '/lab/$materiId/submit',
      body: {'kode': kode},
      token: token,
    );

    if (response['success'] != true) {
      throw ApiException(
        statusCode: 400,
        message: response['message'] as String? ?? 'Gagal submit lab.',
      );
    }

    return LabSubmitResult.fromJson(response['data'] as Map<String, dynamic>);
  }
}
