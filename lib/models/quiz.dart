import 'package:flutter/material.dart';

import 'code_line.dart';

/// Status pengerjaan satu modul kuis.
enum QuizStatus {
  completed, // sudah dikerjakan & nilai bagus
  newChallenge, // belum dikerjakan, wajib
  needsImprovement, // sudah dikerjakan tapi nilai perlu naik
}

/// Satu butir soal pilihan ganda.
class QuizQuestion {
  final int id;
  final String prompt;

  /// Opsional: potongan kode yang ditampilkan di atas pilihan jawaban
  /// (dipakai lewat CodeTerminalCard).
  final List<CodeLine>? codeSnippet;
  final String? codeFilename;

  final String type;
  final List<String> questionImages;
  final List<String> options;
  final List<String?> optionImages;
  final int correctIndex;
  final List<int> correctIndices;
  final String explanation;
  final int poin;
  final int? waktu; // detik per soal
  bool get isEssay => type == 'essay';
  bool get isMultipleAnswer => type == 'multiple_answer';
  List<int> get answerIndices => isMultipleAnswer && correctIndices.isNotEmpty
      ? correctIndices
      : [correctIndex];

  bool get hasExplanation =>
      explanation.trim().isNotEmpty &&
      explanation.trim().toLowerCase() != 'null';

  const QuizQuestion({
    required this.id,
    required this.prompt,
    this.codeSnippet,
    this.codeFilename,
    this.type = 'pilihan_ganda',
    this.questionImages = const [],
    required this.options,
    this.optionImages = const [],
    required this.correctIndex,
    this.correctIndices = const [],
    required this.explanation,
    required this.poin,
    this.waktu,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    // Parse opsi dari response API
    // API mengirim: opsi: [{ teks: "...", penjelasan: "..." }, ...]
    final rawOpsi = json['opsi'] as List<dynamic>? ?? [];
    final opsiList = <String>[];
    final gambarOpsiList = <String?>[];
    final rawGambarPertanyaan =
        json['gambar_pertanyaan'] as List<dynamic>? ?? [];
    String explanation = (json['penjelasan'] ?? json['explanation'] ?? '')
        .toString()
        .trim();
    if (explanation.toLowerCase() == 'null') explanation = '';

    for (final o in rawOpsi) {
      if (o is Map) {
        opsiList.add(o['teks']?.toString() ?? '');
        gambarOpsiList.add(o['gambar']?.toString());
        if (explanation.isEmpty && o['penjelasan'] != null) {
          final p = o['penjelasan'].toString().trim();
          if (p.isNotEmpty && p.toLowerCase() != 'null') {
            explanation = p;
          }
        }
      } else {
        opsiList.add(o.toString());
        gambarOpsiList.add(null);
      }
    }

    final correctIdx = (json['correct_index'] as num?)?.toInt() ?? 0;
    final correctIndices =
        (json['correct_indices'] as List<dynamic>?)
            ?.map((index) => (index as num).toInt())
            .toList() ??
        [];

    return QuizQuestion(
      id: json['id'] ?? 0,
      prompt: json['pertanyaan'] ?? json['prompt'] ?? '',
      type: json['tipe']?.toString() ?? 'pilihan_ganda',
      questionImages: rawGambarPertanyaan
          .map((image) => image.toString())
          .toList(),
      options: opsiList,
      optionImages: gambarOpsiList,
      correctIndex: correctIdx,
      correctIndices: correctIndices,
      explanation: explanation,
      poin: json['poin'] ?? 1,
      waktu: (json['waktu'] as num?)?.toInt(),
    );
  }
}

/// Satu modul kuis (mis. "Kuis Modul 01: HTML Dasar").
class QuizModule {
  final String materiId; // dari URL param, mis "1"
  final String idKuis; // id dari KuisSettings
  final String title; // Kuis Modul 01: HTML Dasar
  final String? category; // html, css, js, web
  final Color accentColor;
  final QuizStatus status;

  final int? score; // null kalau belum dikerjakan
  final int? correctCount;
  final int totalQuestions;
  final int estimatedMinutes;
  final int kkmPercent;

  final String topicLabel; // "Cakupan Tag Sintaks:" / "Target Analisis..."
  final List<String> topicChips;
  final String? topicNote;

  final List<QuizQuestion> questions;

  const QuizModule({
    required this.materiId,
    required this.idKuis,
    required this.title,
    this.category,
    required this.accentColor,
    required this.status,
    this.score,
    this.correctCount,
    required this.totalQuestions,
    required this.estimatedMinutes,
    required this.kkmPercent,
    required this.topicLabel,
    this.topicChips = const [],
    this.topicNote,
    required this.questions,
  });

  bool get isPassing => (score ?? 0) >= kkmPercent;

  factory QuizModule.fromJson(
    Map<String, dynamic> json, {
    required String materiId,
    required String? category,
    required Color accentColor,
  }) {
    final soalList =
        (json['soal'] as List<dynamic>?)
            ?.map((s) => QuizQuestion.fromJson(s as Map<String, dynamic>))
            .toList() ??
        [];

    final totalQuestions = json['total_soal'] ?? soalList.length;
    final kkm = json['kkm'] ?? 75;

    return QuizModule(
      materiId: materiId,
      idKuis: json['id_kuis']?.toString() ?? '',
      title: json['judul_materi'] ?? '',
      category: category,
      accentColor: accentColor,
      status: QuizStatus.newChallenge, // default: belum dikerjakan
      score: null,
      correctCount: null,
      totalQuestions: totalQuestions,
      estimatedMinutes: (totalQuestions * 2).clamp(
        15,
        120,
      ), // estimate 2 min per soal
      kkmPercent: kkm,
      topicLabel: 'Materi Pembelajaran',
      topicChips: const [],
      topicNote: null,
      questions: soalList,
    );
  }
}
