/// Model untuk data lab praktik dari GET /api/lab/{materi}
class LabSession {
  final int id;
  final String idLab;
  final String judul;
  final String deskripsi;
  final String kodeAwal;
  final String tingkatKesulitan;
  final int poinMax;
  final List<dynamic> testCases;

  const LabSession({
    required this.id,
    required this.idLab,
    required this.judul,
    required this.deskripsi,
    required this.kodeAwal,
    required this.tingkatKesulitan,
    required this.poinMax,
    required this.testCases,
  });

  factory LabSession.fromJson(Map<String, dynamic> json) {
    return LabSession(
      id: (json['id'] as num?)?.toInt() ?? 0,
      idLab: json['id_lab'] as String? ?? '',
      judul: json['judul'] as String? ?? '',
      deskripsi: json['deskripsi'] as String? ?? '',
      kodeAwal: json['kode_awal'] as String? ?? '',
      tingkatKesulitan: json['tingkat_kesulitan'] as String? ?? 'mudah',
      poinMax: (json['poin_max'] as num?)?.toInt() ?? 0,
      testCases: json['test_cases'] as List<dynamic>? ?? [],
    );
  }
}

/// Model untuk hasil submit lab dari POST /api/lab/{materi}/submit
class LabSubmitResult {
  final bool isCorrect;
  final int poinDapat;
  final int poinMax;
  final String feedback;

  const LabSubmitResult({
    required this.isCorrect,
    required this.poinDapat,
    required this.poinMax,
    required this.feedback,
  });

  factory LabSubmitResult.fromJson(Map<String, dynamic> json) {
    return LabSubmitResult(
      isCorrect: json['is_correct'] as bool? ?? false,
      poinDapat: (json['poin_dapat'] as num?)?.toInt() ?? 0,
      poinMax: (json['poin_max'] as num?)?.toInt() ?? 0,
      feedback: json['feedback'] as String? ?? '',
    );
  }
}
