import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

/// Provider untuk mengelola state autentikasi siswa (User, status login, loading).
class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isLoading => _isLoading;

  /// Load user dari storage lokal saat aplikasi dimulai.
  Future<void> loadFromStorage() async {
    _isLoading = true;
    notifyListeners();

    try {
      _user = await AuthService.loadUserFromStorage();
    } catch (_) {
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Validasi session aktif via API /student/auth/me.
  Future<void> validateSession() async {
    _isLoading = true;
    notifyListeners();

    try {
      _user = await AuthService.validateSession();
    } catch (_) {
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Login ke API dengan email dan password.
  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      _user = await AuthService.loginWithApi(email, password);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Register user baru ke API.
  Future<User> register({
    required String name,
    required String email,
    required String password,
    String? passwordConfirmation,
    String? kelas,
    String? noHp,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final newUser = await AuthService.registerWithApi(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        kelas: kelas,
        noHp: noHp,
      );
      return newUser;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Logout dari aplikasi dan bersihkan token/user.
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await AuthService.logoutWithApi();
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update profil siswa.
  Future<void> updateProfile({
    required String name,
    required String kelas,
    required String noHp,
    required String email,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      _user = await AuthService.updateProfile(
        name: name,
        kelas: kelas,
        noHp: noHp,
        email: email,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Upload foto profil siswa.
  Future<void> uploadPhoto({
    required List<int> fileBytes,
    required String filename,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      _user = await AuthService.uploadPhoto(
        fileBytes: fileBytes,
        filename: filename,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Ubah password.
  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await AuthService.changePassword(
        currentPassword: currentPassword,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
