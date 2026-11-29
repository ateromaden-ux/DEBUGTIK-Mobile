import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/reading_progress.dart';

void main() {
  group('ReadingProgress Unit Tests', () {
    test('ReadingProgress.fromJson parses correctly', () {
      final json = {
        'halaman_terakhir': 5,
        'total_halaman': 20,
        'selesai': false,
        'terakhir_dibaca': '2026-11-13 10:00:00',
      };
      final progress = ReadingProgress.fromJson(json);
      expect(progress.halamanTerakhir, 5);
      expect(progress.totalHalaman, 20);
      expect(progress.selesai, false);
      expect(progress.persentase, 0.25);
      expect(progress.terakhirDibaca, '2026-11-13 10:00:00');
    });

    test('ReadingProgress calculation edge cases', () {
      final zeroProgress = ReadingProgress(halamanTerakhir: 0, totalHalaman: 0, selesai: false);
      expect(zeroProgress.persentase, 0.0);

      final fullProgress = ReadingProgress(halamanTerakhir: 10, totalHalaman: 10, selesai: true);
      expect(fullProgress.persentase, 1.0);

      final overflowProgress = ReadingProgress(halamanTerakhir: 15, totalHalaman: 10, selesai: true);
      expect(overflowProgress.persentase, 1.0);
    });
  });
}

