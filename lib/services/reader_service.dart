import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/app_config.dart';
import 'api_service.dart';
import 'auth_service.dart';

class ReaderService {
  static Timer? _debounceTimer;
  static http.Client? _downloadClient;
  static final Map<int, Uint8List> _memoryCache = {};

  /// Menyusun URI lengkap dan mencegah double /api/api
  static Uri resolveUri(String endpoint) {
    if (endpoint.startsWith('http://') || endpoint.startsWith('https://')) {
      return Uri.parse(endpoint);
    }
    var base = AppConfig.baseUrl;
    var path = endpoint;
    if (base.endsWith('/api') && path.startsWith('/api/')) {
      base = base.substring(0, base.length - 4);
    } else if (!path.startsWith('/')) {
      path = '/$path';
    }
    return Uri.parse('$base$path');
  }

  /// Mengambil data byte PDF dengan Bearer Token.
  /// Bekerja di semua platform (Web, Android, iOS, Desktop) dengan caching memori & disk.
  static Future<Uint8List> fetchPdfBytes({
    required int attachmentId,
    required String pdfEndpoint,
    String? ukuran,
    void Function(double progress)? onProgress,
  }) async {
    // 1. Cek memory cache (berlaku untuk semua platform termasuk web)
    if (_memoryCache.containsKey(attachmentId)) {
      onProgress?.call(1.0);
      return _memoryCache[attachmentId]!;
    }

    // 2. Cek disk cache jika bukan web
    File? cacheFile;
    if (!kIsWeb) {
      try {
        final sanitizedUkuran = (ukuran ?? '0').replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
        final cacheDir = await getApplicationCacheDirectory();
        cacheFile = File('${cacheDir.path}/pdf_${attachmentId}_$sanitizedUkuran.pdf');
        if (await cacheFile.exists() && (await cacheFile.length()) > 100) {
          final bytes = await cacheFile.readAsBytes();
          // Pastikan header valid PDF (%PDF-)
          if (bytes.length >= 5 &&
              bytes[0] == 0x25 &&
              bytes[1] == 0x50 &&
              bytes[2] == 0x44 &&
              bytes[3] == 0x46) {
            _memoryCache[attachmentId] = bytes;
            onProgress?.call(1.0);
            return bytes;
          } else {
            // Berkas cache tidak valid / corrupt, hapus agar diunduh ulang
            try { await cacheFile.delete(); } catch (_) {}
          }
        }
      } catch (_) {
        // Disk cache error tidak menggagalkan proses download
      }
    }

    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Sesi telah berakhir. Silakan login kembali.',
      );
    }

    final uri = resolveUri(pdfEndpoint);

    _downloadClient?.close();
    _downloadClient = http.Client();

    final request = http.Request('GET', uri)
      ..headers.addAll({
        'Accept': 'application/pdf, application/json',
        'Authorization': 'Bearer $token',
      });

    try {
      final response = await _downloadClient!.send(request);

      if (response.statusCode == 401) {
        throw const ApiException(
          statusCode: 401,
          message: 'Sesi telah berakhir. Silakan masuk kembali.',
        );
      }
      if (response.statusCode == 404) {
        throw const ApiException(
          statusCode: 404,
          message: 'File materi tidak ditemukan di server.',
        );
      }
      if (response.statusCode >= 400) {
        throw ApiException(
          statusCode: response.statusCode,
          message: 'Gagal mengambil dokumen PDF (${response.statusCode}).',
        );
      }

      final contentLength = response.contentLength ?? 0;
      final bytesBuilder = BytesBuilder(copy: false);
      int downloaded = 0;

      await for (final chunk in response.stream) {
        downloaded += chunk.length;
        bytesBuilder.add(chunk);
        if (contentLength > 0 && onProgress != null) {
          onProgress((downloaded / contentLength).clamp(0.0, 1.0));
        }
      }

      final bytes = bytesBuilder.takeBytes();

      // Validasi byte awal PDF (%PDF-)
      if (bytes.length < 5 ||
          bytes[0] != 0x25 ||
          bytes[1] != 0x50 ||
          bytes[2] != 0x44 ||
          bytes[3] != 0x46) {
        throw const ApiException(
          statusCode: 422,
          message: 'Berkas yang diunduh bukan dokumen PDF yang valid atau berkas rusak.',
        );
      }

      _memoryCache[attachmentId] = bytes;

      // Simpan ke disk cache jika bukan web
      if (!kIsWeb && cacheFile != null) {
        try {
          await cacheFile.writeAsBytes(bytes);
        } catch (_) {}
      }

      return bytes;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Pastikan koneksi aktif.',
      );
    }
  }

  /// Mengambil file PDF lokal (untuk platform native).
  static Future<File> fetchPdfFile({
    required int attachmentId,
    required String pdfEndpoint,
    String? ukuran,
    void Function(double progress)? onProgress,
  }) async {
    final bytes = await fetchPdfBytes(
      attachmentId: attachmentId,
      pdfEndpoint: pdfEndpoint,
      ukuran: ukuran,
      onProgress: onProgress,
    );

    final sanitizedUkuran = (ukuran ?? '0').replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
    final cacheDir = await getApplicationCacheDirectory();
    final cacheFile = File('${cacheDir.path}/pdf_${attachmentId}_$sanitizedUkuran.pdf');
    if (!await cacheFile.exists()) {
      await cacheFile.writeAsBytes(bytes);
    }
    return cacheFile;
  }

  /// Ambil progress baca dari server
  static Future<List<Map<String, dynamic>>> getProgress(int materiId) async {
    final token = await AuthService.getToken();
    final res = await ApiService.get(
      '/materi/$materiId/progres-baca',
      token: token,
    );
    final data = res['data'] as List<dynamic>? ?? [];
    return data.cast<Map<String, dynamic>>();
  }

  /// Simpan progres baca dengan debounce 1.5 detik
  static void saveProgressDebounced({
    required int materiId,
    required int attachmentId,
    required int halamanTerakhir,
    required int totalHalaman,
  }) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1500), () {
      saveProgressNow(
        materiId: materiId,
        attachmentId: attachmentId,
        halamanTerakhir: halamanTerakhir,
        totalHalaman: totalHalaman,
      );
    });
  }

  /// Simpan langsung (tanpa debounce, misal saat page dispose)
  static Future<void> saveProgressNow({
    required int materiId,
    required int attachmentId,
    required int halamanTerakhir,
    required int totalHalaman,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) return;

    try {
      await ApiService.put(
        '/materi/$materiId/pdf/$attachmentId/progres',
        token: token,
        body: {
          'halaman_terakhir': halamanTerakhir,
          'total_halaman': totalHalaman,
        },
      );
    } catch (_) {
      // Supress network error on background progress save
    }
  }

  /// Unduh PDF ke file lokal sementara untuk disimpan oleh user
  static Future<File> prepareDownloadFile({
    required int materiId,
    required int attachmentId,
    required String downloadEndpoint,
    required String filename,
    void Function(double progress)? onProgress,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Sesi berakhir. Silakan login kembali.',
      );
    }

    final uri = resolveUri(downloadEndpoint);

    final request = http.Request('GET', uri)
      ..headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/pdf, application/json',
      });

    final client = http.Client();
    try {
      final response = await client.send(request);

      if (response.statusCode == 403) {
        throw const ApiException(
          statusCode: 403,
          message: 'Guru tidak mengizinkan pengunduhan untuk materi ini.',
        );
      }
      if (response.statusCode == 404) {
        throw const ApiException(
          statusCode: 404,
          message: 'File tidak ditemukan.',
        );
      }
      if (response.statusCode >= 400) {
        throw ApiException(
          statusCode: response.statusCode,
          message: 'Gagal mengunduh file (${response.statusCode}).',
        );
      }

      final contentLength = response.contentLength ?? 0;
      int downloaded = 0;
      final tempDir = await getTemporaryDirectory();
      final targetFile = File('${tempDir.path}/$filename');
      final sink = targetFile.openWrite();

      await for (final chunk in response.stream) {
        downloaded += chunk.length;
        sink.add(chunk);
        if (contentLength > 0 && onProgress != null) {
          onProgress((downloaded / contentLength).clamp(0.0, 1.0));
        }
      }

      await sink.flush();
      await sink.close();
      client.close();
      return targetFile;
    } catch (e) {
      client.close();
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi terputus saat mengunduh. Silakan coba lagi.',
      );
    }
  }

  static void dispose() {
    _debounceTimer?.cancel();
    _downloadClient?.close();
  }
}
