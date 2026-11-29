class AppConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '1089690190299-k5s28oh0v25vgeo1ekt4m63aecg059o7.apps.googleusercontent.com',
  );

  /// Uses the hosted API by default. Override with --dart-define for local development.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }

    return 'https://debugtik.my.id/api';
  }
}
