import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

import '../models/user.dart';
import 'api_service.dart';

/// Service untuk autentikasi siswa via API Laravel DebugTIK.
/// Menyimpan token dan user data secara lokal di device.
///
/// Login hanya diizinkan via API — tidak ada mode offline / fake login.
/// Jika koneksi gagal, [ApiException] dengan statusCode 0 dilempar.
class AuthService {
  AuthService._();

  static const String _keyApiToken = 'api_token';
  static const String _keyUserData = 'user_data';

  /// Current user yang sedang login (dari local storage).
  static User? currentUser;

  static final ValueNotifier<User?> userNotifier = ValueNotifier(null);

  static void _updateUser(User? user) {
    currentUser = user;
    userNotifier.value = user;
  }

  /// Ambil token dari storage.
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyApiToken);
  }

  /// Cek apakah ada token yang tersimpan.
  static Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  /// Login ke API dengan email dan password.
  /// Returns User object jika sukses.
  /// Throws [ApiException] jika gagal (401, 422, 500, atau koneksi gagal).
  static Future<User> loginWithApi(String email, String password) async {
    final response = await ApiService.post(
      '/student/auth/login',
      body: {'email': email, 'password': password},
      redirectOnUnauthorized: false,
    );

    return _persistLoginResponse(response);
  }

  /// Login siswa menggunakan Google ID token yang diverifikasi oleh API.
  static Future<User> loginWithGoogleIdToken(String idToken) async {
    final response = await ApiService.post(
      '/student/auth/google',
      body: {'id_token': idToken},
      redirectOnUnauthorized: false,
    );

    return _persistLoginResponse(response);
  }

  static Future<User> _persistLoginResponse(
    Map<String, dynamic> response,
  ) async {
    // Ambil token dari data atau top-level (backward compat)
    final data = response['data'] as Map<String, dynamic>?;
    final token = (data?['token'] ?? response['token']) as String?;

    if (token == null || token.isEmpty) {
      throw const ApiException(
        statusCode: 0,
        message: 'Token tidak diterima dari server.',
      );
    }

    // Ambil user dari data atau top-level
    final userData =
        (data?['user'] ?? response['user']) as Map<String, dynamic>?;
    if (userData == null) {
      throw const ApiException(
        statusCode: 0,
        message: 'Data user tidak diterima dari server.',
      );
    }

    final user = User.fromJson(userData);
    await _saveToken(token);
    await _saveUser(user);
    _updateUser(user);
    return user;
  }

  /// Register user baru ke API (tabel students).
  /// Returns User object jika sukses.
  /// TIDAK auto-login — user harus login manual setelah registrasi.
  static Future<User> registerWithApi({
    required String name,
    required String email,
    required String password,
    String? passwordConfirmation,
    String? kelas,
    String? noHp,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation ?? password,
    };
    if (kelas != null && kelas.isNotEmpty) body['kelas'] = kelas;
    if (noHp != null && noHp.isNotEmpty) body['no_hp'] = noHp;

    final response = await ApiService.post(
      '/student/auth/register',
      body: body,
    );

    // Register tidak mengembalikan token — hanya data user
    final data = response['data'] as Map<String, dynamic>?;
    final userData = data?['user'] as Map<String, dynamic>?;
    if (userData == null) {
      throw const ApiException(
        statusCode: 0,
        message: 'Data user tidak diterima dari server.',
      );
    }

    return User.fromJson(userData);
  }

  /// Logout dari API. Panggil endpoint logout lalu hapus token lokal.
  static Future<void> logoutWithApi() async {
    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      try {
        await ApiService.post('/student/auth/logout', token: token);
      } catch (_) {
        // Tetap hapus token meskipun API call gagal
      }
    }
    await _clearToken();
    await _clearUser();
    _updateUser(null);
  }

  /// Validasi session dengan memanggil /auth/me.
  /// Returns User jika token valid.
  /// Returns null jika tidak ada token atau 401.
  static Future<User?> validateSession() async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      currentUser = null;
      return null;
    }

    try {
      final response = await ApiService.get('/student/auth/me', token: token);

      // Response: { success: true, data: {...} }
      final userData = response['data'] as Map<String, dynamic>?;
      if (userData == null) {
        await _clearToken();
        _updateUser(null);
        return null;
      }

      final user = User.fromJson(userData);
      await _saveUser(user);
      _updateUser(user);
      return user;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _clearToken();
        await _clearUser();
        _updateUser(null);
        return null;
      }
      // Network error: load dari storage agar app tidak crash saat offline
      if (e.statusCode == 0) {
        return loadUserFromStorage();
      }
      return null;
    }
  }

  /// Load user dari local storage (tanpa validasi API).
  static Future<User?> loadUserFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_keyUserData);
    if (userJson != null && userJson.isNotEmpty) {
      try {
        _updateUser(User.fromJsonString(userJson));
        return currentUser;
      } catch (_) {
        _updateUser(null);
        return null;
      }
    }
    return null;
  }

  /// Cek apakah user sedang login (token ada + user tersimpan).
  static Future<bool> isLoggedIn() async {
    if (!await hasToken()) return false;
    final user = await loadUserFromStorage();
    return user != null;
  }

  // ─── Private helpers ───────────────────────────────────────────────

  static Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApiToken, token);
  }

  static Future<void> _clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyApiToken);
  }

  static Future<void> _saveUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserData, user.toJsonString());
  }

  static Future<void> _clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserData);
  }

  static Future<User> updateProfile({
    required String name,
    required String kelas,
    required String noHp,
    required String email,
  }) async {
    final token = await getToken();
    final response = await ApiService.put(
      '/student/auth/profile',
      token: token,
      body: {'name': name, 'kelas': kelas, 'no_hp': noHp},
    );

    final userData = response['data'] as Map<String, dynamic>;
    final user = User.fromJson(userData);
    await _saveUser(user);
    _updateUser(user);
    return user;
  }

  static Future<User> uploadPhoto({
    required List<int> fileBytes,
    required String filename,
  }) async {
    final token = await getToken();
    final response = await ApiService.postMultipart(
      '/student/auth/profile/photo',
      token: token,
      fileBytes: fileBytes,
      filename: filename,
      fileKey: 'foto',
    );

    final userData = response['data'] as Map<String, dynamic>;
    final user = User.fromJson(userData);
    await _saveUser(user);
    _updateUser(user);
    return user;
  }

  static Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    final token = await getToken();
    await ApiService.put(
      '/student/auth/password',
      token: token,
      body: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  /// Minta pengiriman kode OTP reset kata sandi ke email.
  static Future<Map<String, dynamic>> requestPasswordResetOtp(
    String email,
  ) async {
    final response = await ApiService.post(
      '/auth/forgot-password',
      body: {'email': email},
    );
    return response;
  }

  /// Verifikasi kode OTP 6-digit.
  static Future<Map<String, dynamic>> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async {
    final response = await ApiService.post(
      '/auth/verify-otp',
      body: {'email': email, 'otp': otp},
    );
    return response;
  }

  /// Simpan kata sandi baru setelah OTP diverifikasi.
  static Future<Map<String, dynamic>> resetPasswordWithOtp({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await ApiService.post(
      '/auth/reset-password',
      body: {
        'email': email,
        'otp': otp,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    return response;
  }

  /// Bersihkan token dan data user lokal (dipakai saat 401 redirect).
  static Future<void> clearLocalSession() async {
    await _clearToken();
    await _clearUser();
    _updateUser(null);
  }

  // ─── Legacy compatibility ──────────────────────────────────────────
  static Future<void> logout() async => logoutWithApi();
  static Future<bool> isLoggedInOld() async => isLoggedIn();
  static Future<String?> getStudentName() async => currentUser?.name;
  static Future<String?> getStudentId() async => currentUser?.id.toString();
}
