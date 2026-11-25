class ReadingProgress {
  final int halamanTerakhir;
  final int totalHalaman;
  final bool selesai;
  final String? terakhirDibaca;

  const ReadingProgress({
    required this.halamanTerakhir,
    required this.totalHalaman,
    required this.selesai,
    this.terakhirDibaca,
  });

  double get persentase {
    if (totalHalaman <= 0) return 0.0;
    return (halamanTerakhir / totalHalaman).clamp(0.0, 1.0);
  }

  factory ReadingProgress.fromJson(Map<String, dynamic> json) {
    final ht = (json['halaman_terakhir'] as num?)?.toInt() ?? 1;
    final th = (json['total_halaman'] as num?)?.toInt() ?? 1;
    final s = json['selesai'] as bool? ?? (ht >= th && th > 0);
    return ReadingProgress(
      halamanTerakhir: ht,
      totalHalaman: th,
      selesai: s,
      terakhirDibaca: json['terakhir_dibaca'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'halaman_terakhir': halamanTerakhir,
      'total_halaman': totalHalaman,
      'selesai': selesai,
      if (terakhirDibaca != null) 'terakhir_dibaca': terakhirDibaca,
    };
  }
}

