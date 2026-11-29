import 'package:flutter/material.dart';

import '../models/quiz.dart';
import '../theme/app_colors.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'offline_cache_service.dart';

/// Service untuk operasi kuis via API DebugTIK.
class QuizService {
  QuizService._();

  static Color _getAccentColor(String? category) {
    switch (category?.toLowerCase()) {
      case 'html':
        return AppColors.orange500;
      case 'css':
        return AppColors.sky500;
      case 'js':
        return AppColors.amber500;
      case 'web':
        return AppColors.emerald500;
      default:
        return AppColors.sky500;
    }
  }

  /// GET /api/kuis/{materiId}
  /// Ambil soal kuis untuk materi tertentu.
  /// Lempar [ApiException] jika koneksi gagal — jangan pakai dummy secara diam-diam.
  /// Jika statusCode == 0 (network error), boleh tampilkan data offline dengan banner.
  static Future<QuizModule> getQuiz({
    required String materiId,
    String? category,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Token tidak ditemukan. Silakan login ulang.',
      );
    }

    try {
      final response = await ApiService.get('/kuis/$materiId', token: token);

      if (response['success'] != true) {
        throw ApiException(
          statusCode: 400,
          message: response['message'] as String? ?? 'Gagal mengambil kuis.',
        );
      }

      final data = response['data'] as Map<String, dynamic>;
      await OfflineCacheService.cacheQuizModule(materiId, data);
      final accentColor = _getAccentColor(category);
      return QuizModule.fromJson(
        data,
        materiId: materiId,
        category: category,
        accentColor: accentColor,
      );
    } on ApiException catch (e) {
      if (e.statusCode != 0) rethrow;
      final cached = await OfflineCacheService.getCachedQuizModule(materiId);
      if (cached == null) rethrow;
      final accentColor = _getAccentColor(category);
      return QuizModule.fromJson(
        cached,
        materiId: materiId,
        category: category,
        accentColor: accentColor,
      );
    }
  }

  /// POST /api/kuis/{materiId}/submit
  /// Submit jawaban kuis.
  /// Lempar [ApiException] jika gagal — jangan hitung skor offline secara diam-diam.
  static Future<QuizSubmitResult> submitQuiz({
    required String materiId,
    required List<Map<String, dynamic>> jawaban,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Token tidak ditemukan. Silakan login ulang.',
      );
    }

    try {
      final response = await ApiService.post(
        '/kuis/$materiId/submit',
        body: {'jawaban': jawaban},
        token: token,
      );

      if (response['success'] != true) {
        throw ApiException(
          statusCode: 400,
          message: response['message'] as String? ?? 'Gagal submit kuis.',
        );
      }

      final data = response['data'] as Map<String, dynamic>;
      return QuizSubmitResult.fromJson(data);
    } on ApiException catch (e) {
      if (e.statusCode != 0) rethrow;
      await OfflineCacheService.queueQuizSubmission(
        materiId: materiId,
        jawaban: jawaban,
      );
      throw const ApiException(
        statusCode: 0,
        message:
            'Jawaban tersimpan offline dan akan dikirim saat koneksi kembali.',
      );
    }
  }
}

/// Hasil submit kuis dari API.
class QuizSubmitResult {
  final int poinDapat;
  final int totalPoin;
  final int persentase;
  final int nilaiAkhir;
  final bool lulus;
  final int kkm;
  final String pesan;
  final List<QuizAnswerResult> hasilPerSoal;

  const QuizSubmitResult({
    required this.poinDapat,
    required this.totalPoin,
    required this.persentase,
    required this.nilaiAkhir,
    required this.lulus,
    required this.kkm,
    required this.pesan,
    required this.hasilPerSoal,
  });

  factory QuizSubmitResult.fromJson(Map<String, dynamic> json) {
    final hasilList =
        (json['hasil_per_soal'] as List<dynamic>?)
            ?.map((h) => QuizAnswerResult.fromJson(h as Map<String, dynamic>))
            .toList() ??
        [];
    final persentase = (json['persentase'] as num?)?.toInt() ?? 0;
    final lulus = json['lulus'] as bool? ?? false;
    final pesan = (json['pesan'] as String?)?.trim();

    return QuizSubmitResult(
      poinDapat: (json['poin_dapat'] as num?)?.toInt() ?? 0,
      totalPoin: (json['total_poin'] as num?)?.toInt() ?? 0,
      persentase: persentase,
      nilaiAkhir: (json['nilai_akhir'] as num?)?.toInt() ?? persentase,
      lulus: lulus,
      kkm: (json['kkm'] as num?)?.toInt() ?? 75,
      pesan: pesan != null && pesan.isNotEmpty
          ? pesan
          : lulus
          ? 'Selamat! Nilaimu sudah memenuhi KKM. Pertahankan semangat belajarmu!'
          : 'Belum lulus kali ini. Pelajari kembali materi yang belum dikuasai, lalu coba lagi. Jangan menyerah, kamu pasti bisa!',
      hasilPerSoal: hasilList,
    );
  }
}

/// Detail jawaban per soal dari submit result.
class QuizAnswerResult {
  final int idSoal;
  final String pertanyaan;
  final String tipe;
  final List<String> jawabanSiswa;
  final List<String>? kunciJawaban;
  final String? penjelasan;
  final bool benar;
  final int? poinDapat;
  final int poinMax;

  const QuizAnswerResult({
    required this.idSoal,
    required this.pertanyaan,
    required this.tipe,
    required this.jawabanSiswa,
    this.kunciJawaban,
    this.penjelasan,
    required this.benar,
    this.poinDapat,
    required this.poinMax,
  });

  factory QuizAnswerResult.fromJson(Map<String, dynamic> json) {
    return QuizAnswerResult(
      idSoal: (json['id_soal'] as num?)?.toInt() ?? 0,
      pertanyaan: json['pertanyaan'] as String? ?? '',
      tipe: json['tipe'] as String? ?? 'pilihan_ganda',
      jawabanSiswa:
          (json['jawaban_siswa'] as List<dynamic>?)
              ?.map((j) => j.toString())
              .toList() ??
          [],
      kunciJawaban: json['kunci_jawaban'] != null
          ? (json['kunci_jawaban'] as List<dynamic>)
                .map((k) => k.toString())
                .toList()
          : null,
      penjelasan: json['penjelasan'] as String?,
      benar: json['benar'] as bool? ?? false,
      poinDapat: (json['poin_dapat'] as num?)?.toInt(),
      poinMax: (json['poin_max'] as num?)?.toInt() ?? 0,
    );
  }
}
