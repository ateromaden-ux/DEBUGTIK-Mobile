import 'package:flutter/material.dart';

/// Palet warna aplikasi (meniru Tailwind slate / sky / amber / emerald).
/// Dipisah agar bisa dipakai di semua widget & halaman tanpa duplikasi.
class AppColors {
  static const primaryBlue = Color(0xFF005B8F);
  static const backgroundColor = Color(0xFFF4F7FA);
  static const headingColor = Color(0xFF1E293B);
  static const subtitleColor = Color(0xFF64748B);
  static const whiteSurface = Color(0xFFFFFFFF);

  static const sky50 = Color(0xFFF0F9FF);
  static const sky100 = Color(0xFFE0F2FE);
  static const sky200 = Color(0xFFBAE6FD);
  static const sky500 = Color(0xFF0EA5E9);
  static const sky600 = Color(0xFF0284C7);
  static const sky700 = Color(0xFF0369A1);

  static const slate50 = Color(0xFFF8FAFC);
  static const slate100 = Color(0xFFF1F5F9);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const slate600 = Color(0xFF475569);
  static const slate700 = Color(0xFF334155);
  static const slate800 = Color(0xFF1E293B);
  static const slate900 = Color(0xFF0F172A);

  static const quizCanvas = Color(0xFFDCE8F5);
  static const quizSurface = Color(0xFFF0F6FC);
  static const quizOptionSurface = Color(0xFFE8F1FA);
  static const quizBorder = Color(0xFFB7CBDD);
  static const quizChrome = Color(0xFF102E46);
  static const quizChromeMuted = Color(0xFF24465F);
  static const quizDisabledAction = Color(0xFF36546B);
  static const quizDisabledActionText = Color(0xFFCFDCE7);
  static const quizWarningSurface = Color(0xFF5D2938);

  static const emerald50 = Color(0xFFECFDF5);
  static const emerald200 = Color(0xFFA7F3D0);
  static const emerald300 = Color(0xFF6EE7B7);
  static const emerald500 = Color(0xFF10B981);
  static const emerald600 = Color(0xFF059669);
  static const emerald700 = Color(0xFF047857);
  static const emerald950 = Color(0xFF022C22);

  static const amber50 = Color(0xFFFFFBEB);
  static const amber100 = Color(0xFFFEF3C7);
  static const amber200 = Color(0xFFFDE68A);
  static const amber300 = Color(0xFFFCD34D);
  static const amber500 = Color(0xFFF59E0B);
  static const amber700 = Color(0xFFB45309);
  static const amber800 = Color(0xFF92400E);
  static const amber900 = Color(0xFF78350F);

  static const orange50 = Color(0xFFFFF7ED);
  static const orange100 = Color(0xFFFFEDD5);
  static const orange500 = Color(0xFFF97316);
  static const orange600 = Color(0xFFEA580C);

  static const rose300 = Color(0xFFFDA4AF);
  static const rose400 = Color(0xFFFB7185);
  static const rose500 = Color(0xFFF43F5E);

  // ── Reader / PDF Viewer tokens ──────────────────────────────────────────
  /// Aksen utama reader (teal brand)
  static const readerAccent = Color(0xFF1E6E8C);

  /// Latar layar reader (biru-teal sangat muda)
  static const readerBg = Color(0xFFEEF6FA);

  /// Border dan track progress
  static const readerBorder = Color(0xFFD3E3EB);

  /// Highlight / placeholder lembut
  static const readerHighlight = Color(0xFFDCEFF6);

  /// Toolbar bawah melayang
  static const readerToolbarBg = Color(0xFF1E293B);

  /// Latar sepia
  static const readerSepiaBg = Color(0xFFFBF0D9);

  /// Teks sepia
  static const readerSepiaText = Color(0xFF5F4B32);

  /// Latar gelap
  static const readerDarkBg = Color(0xFF1A2332);

  /// Helper untuk warna teks utama yang adaptif terhadap mode cerah / gelap
  static Color textPrimary(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  /// Helper untuk warna teks sekunder yang adaptif
  static Color textSecondary(BuildContext context) {
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  /// Helper untuk warna teks redup / muted yang adaptif
  static Color textMuted(BuildContext context) {
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  /// Helper untuk background kartu yang adaptif
  static Color cardBackground(BuildContext context) {
    return Theme.of(context).colorScheme.surfaceContainerLow;
  }

  /// Helper untuk border kartu yang adaptif
  static Color cardBorder(BuildContext context) {
    return Theme.of(context).colorScheme.outlineVariant;
  }

  static Color fieldBackground(BuildContext context, {required bool readOnly}) {
    final scheme = Theme.of(context).colorScheme;
    return readOnly ? scheme.surfaceContainerLow : scheme.surfaceContainerHigh;
  }
}
