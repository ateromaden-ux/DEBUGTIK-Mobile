import 'package:flutter/foundation.dart';

class AppConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Otomatis mendeteksi platform:
  /// - Web / Desktop: http://127.0.0.1:8000/api
  /// - Android Emulator: http://10.0.2.2:8000/api
  /// - Custom (override lewat --dart-define=API_BASE_URL=...)
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }

    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api';
    }

    // Default untuk Android emulator
    return 'http://10.0.2.2:8000/api';
  }
}
