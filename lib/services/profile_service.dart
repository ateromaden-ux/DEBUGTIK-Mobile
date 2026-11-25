import 'api_service.dart';
import 'auth_service.dart';

class ProfileService {
  static Future<Map<String, dynamic>> getProfile() async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Token tidak ditemukan. Silakan login ulang.',
      );
    }

    final response = await ApiService.get('/student/auth/me', token: token);
    final data = response['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ApiException(
        statusCode: 0,
        message: 'Data profil tidak tersedia dari server.',
      );
    }
    return data;
  }

  /// Progress dihitung dari GET /materi — field `progres` tiap materi.
  static Future<List<dynamic>> getProgress() async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Token tidak ditemukan. Silakan login ulang.',
      );
    }

    final response = await ApiService.get('/materi', token: token);
    return response['data'] as List<dynamic>? ?? [];
  }
}
