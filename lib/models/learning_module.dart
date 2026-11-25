import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Model data untuk satu kartu modul pembelajaran di HomePage.
class LearningModule {
  final int id; // dari API
  final String code; // MOD-01
  final String idMateri; // MAT-01
  final String category; // html | css | js | web | api
  final String categoryLabel; // HTML Dasar
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color iconBorder;
  final Color accentColor; // warna untuk kuis
  final String level; // Pemula
  final String duration; // 15 mnt
  final String title;
  final String description;
  final IconData bugIcon;
  final Color bugIconColor;
  final Color bugTextColor;
  final String bugSnippet;
  final String caseCount; // 6 Kasus
  final String quizCount; // KUIS_TIK: 4 Soal
  final String labCount; // LAB_PRAKTIK: 2 Sesi
  final double progressPercent; // 0.0 - 1.0
  final bool isCompleted; // Sudah selesai
  final String? pdfUrl; // URL PDF materi (opsional), dibuka via WebView

  const LearningModule({
    required this.id,
    required this.code,
    required this.idMateri,
    required this.category,
    required this.categoryLabel,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.iconBorder,
    required this.accentColor,
    required this.level,
    required this.duration,
    required this.title,
    required this.description,
    required this.bugIcon,
    required this.bugIconColor,
    required this.bugTextColor,
    required this.bugSnippet,
    required this.caseCount,
    required this.quizCount,
    required this.labCount,
    this.progressPercent = 0.0,
    this.isCompleted = false,
    this.pdfUrl,
  });

  /// Parse dari API Laravel response.
  /// API returns: { id, id_materi, judul, deskripsi, kategori, level, estimasi_waktu, kuis, attachments }
  static LearningModule fromJson(Map<String, dynamic> json) {
    final kategoriBab = json['kategori'] as String? ?? 'HTML Dasar';
    final category = _mapKategori(kategoriBab);
    final accentColor = _getAccentColorForCategory(category);
    
    return LearningModule(
      id: json['id'] as int? ?? 0,
      code: 'MOD-${json['id']}',
      idMateri: json['id_materi'] as String? ?? '',
      category: category,
      categoryLabel: kategoriBab,
      icon: _getIconForCategory(category),
      iconColor: _getColorForCategory(category)['text'] as Color,
      iconBg: _getColorForCategory(category)['bg'] as Color,
      iconBorder: _getColorForCategory(category)['border'] as Color,
      accentColor: accentColor,
      level: json['level'] as String? ?? 'Pemula',
      duration: '${json['estimasi_waktu'] ?? 15} mnt',
      title: json['judul'] as String? ?? 'Untitled',
      description: json['deskripsi'] as String? ?? '',
      bugIcon: Icons.bug_report_outlined,
      bugIconColor: AppColors.rose400,
      bugTextColor: AppColors.rose300,
      bugSnippet: json['judul'] as String? ?? '',
      caseCount: '${json['kuis']?['total_soal'] ?? 0} Soal',
      quizCount: '${(json['kuis']?['total_soal'] as num?)?.toInt() ?? 0} Soal',
      labCount: '${(json['lab']?['total'] as num?)?.toInt() ?? 0} Sesi',
      progressPercent: ((json['progres']?['persentase_selesai'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 100.0) / 100.0,
      isCompleted: json['progres']?['status_selesai'] as bool? ?? false,
      pdfUrl: json['pdf_url'] as String?,
    );
  }

  /// Map kategori dari API ke format UI.
  static String _mapKategori(String apiKategori) {
    final lower = apiKategori.toLowerCase();
    if (lower.contains('html')) return 'html';
    if (lower.contains('css')) return 'css';
    if (lower.contains('js') || lower.contains('javascript')) return 'js';
    if (lower.contains('web') || lower.contains('responsif')) return 'web';
    if (lower.contains('api') || lower.contains('rest') || lower.contains('http')) return 'api';
    return 'html'; // default
  }

  /// Icon untuk kategori.
  static IconData _getIconForCategory(String category) {
    return switch (category) {
      'html' => Icons.language,
      'css' => Icons.palette,
      'js' => Icons.code,
      'web' => Icons.web,
      'api' => Icons.cloud_outlined,
      _ => Icons.help_outline,
    };
  }

  /// Warna untuk kategori di module card.
  static Map<String, dynamic> _getColorForCategory(String category) {
    return switch (category) {
      'html' => {
        'text': AppColors.orange600,
        'bg': AppColors.orange50,
        'border': AppColors.amber200,
      },
      'css' => {
        'text': AppColors.sky600,
        'bg': AppColors.sky50,
        'border': AppColors.sky200,
      },
      'js' => {
        'text': AppColors.amber700,
        'bg': AppColors.amber50,
        'border': AppColors.amber200,
      },
      'web' => {
        'text': AppColors.emerald600,
        'bg': AppColors.emerald50,
        'border': AppColors.emerald200,
      },
      'api' => {
        'text': AppColors.emerald600,
        'bg': AppColors.emerald50,
        'border': AppColors.emerald200,
      },
      _ => {
        'text': AppColors.slate600,
        'bg': AppColors.slate50,
        'border': AppColors.slate200,
      },
    };
  }

  /// Warna accent untuk kuis card.
  static Color _getAccentColorForCategory(String category) {
    return switch (category) {
      'html' => AppColors.orange500,
      'css' => AppColors.sky500,
      'js' => AppColors.amber500,
      'web' => AppColors.emerald500,
      'api' => AppColors.emerald500,
      _ => AppColors.sky500,
    };
  }

  /// Dipakai oleh fitur pencarian di HomePage.
  String get searchHaystack =>
      '$title $description $categoryLabel $bugSnippet'.toLowerCase();
}

/// Model sederhana untuk pill kategori filter.
class CategoryPill {
  final String label;
  final String value;
  const CategoryPill({required this.label, required this.value});
}
