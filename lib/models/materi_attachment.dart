import 'reading_progress.dart';

class MateriAttachment {
  final int id;
  final String namaFile;
  final String? mimeType;
  final String ukuran;
  final bool isPdf;
  final bool bolehUnduh;
  final String? pdfEndpoint;
  final String? downloadEndpoint;
  final ReadingProgress? progres;

  const MateriAttachment({
    required this.id,
    required this.namaFile,
    this.mimeType,
    required this.ukuran,
    required this.isPdf,
    required this.bolehUnduh,
    this.pdfEndpoint,
    this.downloadEndpoint,
    this.progres,
  });

  String get ukuranLabel => ukuran.isNotEmpty ? ukuran : 'PDF';

  bool get sudahDibaca => progres?.selesai ?? false;
  bool get sedangDibaca => !sudahDibaca && (progres?.halamanTerakhir ?? 0) > 1;
  String get statusLabel => sudahDibaca
      ? 'Selesai'
      : sedangDibaca
          ? 'Sedang dibaca'
          : 'Belum dibaca';

  factory MateriAttachment.fromJson(Map<String, dynamic> json) {
    String formattedUkuran = '';
    final rawUkuran = json['ukuran'];
    if (rawUkuran is num) {
      final u = rawUkuran.toInt();
      if (u < 1024) {
        formattedUkuran = '$u B';
      } else if (u < 1024 * 1024) {
        formattedUkuran = '${(u / 1024).toStringAsFixed(1)} KB';
      } else {
        formattedUkuran = '${(u / (1024 * 1024)).toStringAsFixed(1)} MB';
      }
    } else if (rawUkuran is String) {
      formattedUkuran = rawUkuran;
    }

    return MateriAttachment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      namaFile: json['nama_file'] as String? ?? 'Dokumen.pdf',
      mimeType: json['mime_type'] as String?,
      ukuran: formattedUkuran,
      isPdf: json['is_pdf'] as bool? ?? true,
      bolehUnduh: json['boleh_unduh'] as bool? ?? true,
      pdfEndpoint: json['pdf_endpoint'] as String?,
      downloadEndpoint: json['download_endpoint'] as String?,
      progres: json['progres'] != null && json['progres'] is Map<String, dynamic>
          ? ReadingProgress.fromJson(json['progres'] as Map<String, dynamic>)
          : null,
    );
  }
}

