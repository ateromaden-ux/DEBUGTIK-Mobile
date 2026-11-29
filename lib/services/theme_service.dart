import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk mengelola tema aplikasi (Mode Cerah & Gelap)
/// menggunakan SharedPreferences agar preferensi pengguna tersimpan permanen.
class ThemeService {
  static const String _keyThemeMode = 'app_theme_mode';

  /// Notifier tema aktif yang dapat didengarkan oleh MaterialApp
  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  /// Inisialisasi: baca nilai dari SharedPreferences saat aplikasi dijalankan
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_keyThemeMode);
      if (saved == 'dark') {
        themeModeNotifier.value = ThemeMode.dark;
      } else if (saved == 'light') {
        themeModeNotifier.value = ThemeMode.light;
      } else {
        themeModeNotifier.value = ThemeMode.light;
      }
    } catch (_) {
      themeModeNotifier.value = ThemeMode.light;
    }
  }

  /// Toggle antara mode cerah dan gelap
  static Future<void> toggleTheme() async {
    final nextMode = themeModeNotifier.value == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    await setThemeMode(nextMode);
  }

  /// Set mode tema secara eksplisit (ThemeMode.light atau ThemeMode.dark)
  static Future<void> setThemeMode(ThemeMode mode) async {
    themeModeNotifier.value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _keyThemeMode,
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {}
  }

  /// Cek apakah mode gelap sedang aktif
  static bool get isDarkMode => themeModeNotifier.value == ThemeMode.dark;
}
