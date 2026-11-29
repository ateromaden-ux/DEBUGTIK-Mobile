import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/app_config.dart';
import 'api_service.dart';
import 'offline_cache_service.dart';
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

  static Future<Uint8List> fetchAttachmentBytes({
    required String endpoint,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Sesi telah berakhir. Silakan login kembali.',
      );
    }

    final client = http.Client();
    try {
      final response = await client.get(
        resolveUri(endpoint),
        headers: {
          'Accept': 'image/*, application/vnd.openxmlformats-officedocument.wordprocessingml.document, application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 401) {
        throw const ApiException(
          statusCode: 401,
          message: 'Sesi telah berakhir. Silakan masuk kembali.',
        );
      }
      if (response.statusCode == 403) {
        throw const ApiException(
          statusCode: 403,
          message: 'Guru tidak mengizinkan akses ke berkas ini.',
        );
      }
      if (response.statusCode == 404) {
        throw const ApiException(
          statusCode: 404,
          message: 'Berkas materi tidak ditemukan di server.',
        );
      }
      if (response.statusCode >= 400) {
        throw ApiException(
          statusCode: response.statusCode,
          message: 'Gagal mengambil berkas (${response.statusCode}).',
        );
      }

      return response.bodyBytes;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Pastikan koneksi aktif.',
      );
    } finally {
      client.close();
    }
  }

  static Future<File> prepareAttachmentDownloadFile({
    required String endpoint,
    required String filename,
    required int attachmentId,
  }) async {
    final bytes = await fetchAttachmentBytes(endpoint: endpoint);
    final safeFilename = filename
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .trim();
    final normalizedFilename =
        safeFilename.isEmpty || safeFilename == '.' || safeFilename == '..'
        ? 'attachment_$attachmentId'
        : safeFilename;
    final tempDir = await getTemporaryDirectory();
    final targetFile = File('${tempDir.path}/$normalizedFilename');
    await targetFile.writeAsBytes(bytes, flush: true);
    return targetFile;
  }

  /// Mengambil data byte PDF dengan Bearer Token.
  /// Bekerja di semua platform (Web, Android, iOS, Desktop) dengan caching memori & disk.
  static Future<Uint8List> fetchPdfBytes({
    required int attachmentId,
    required String pdfEndpoint,
    String? ukuran,
    void Function(double progress)? onProgress,
    bool forceRefresh = false,
  }) async {
    // 1. Cek memory cache (berlaku untuk semua platform termasuk web)
    if (!forceRefresh && _memoryCache.containsKey(attachmentId)) {
      onProgress?.call(1.0);
      return _memoryCache[attachmentId]!;
    }

    // 2. Cek disk cache jika bukan web
    File? cacheFile;
    if (!kIsWeb) {
      try {
        final sanitizedUkuran = (ukuran ?? '0').replaceAll(
          RegExp(r'[^a-zA-Z0-9]'),
          '_',
        );
        final cacheDir = await getApplicationCacheDirectory();
        cacheFile = File(
          '${cacheDir.path}/pdf_${attachmentId}_$sanitizedUkuran.pdf',
        );
        if (!forceRefresh &&
            await cacheFile.exists() &&
            (await cacheFile.length()) > 100) {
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
            try {
              await cacheFile.delete();
            } catch (_) {}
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

    final sanitizedUkuran = (ukuran ?? '0').replaceAll(
      RegExp(r'[^a-zA-Z0-9]'),
      '_',
    );
    final cacheDir = await getApplicationCacheDirectory();
    final cacheFile = File(
      '${cacheDir.path}/pdf_${attachmentId}_$sanitizedUkuran.pdf',
    );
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
    await OfflineCacheService.saveReadingProgress(
      materiId: materiId,
      attachmentId: attachmentId,
      halamanTerakhir: halamanTerakhir,
      totalHalaman: totalHalaman,
    );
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
      await OfflineCacheService.queueReadingProgress(
        materiId: materiId,
        attachmentId: attachmentId,
        halamanTerakhir: halamanTerakhir,
        totalHalaman: totalHalaman,
      );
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
    final safeFilename = _safePdfFilename(filename, attachmentId);
    try {
      final response = await client.send(request);

      if (response.statusCode == 401) {
        throw const ApiException(
          statusCode: 401,
          message: 'Sesi telah berakhir. Silakan login kembali.',
        );
      }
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
      final targetFile = File('${tempDir.path}/$safeFilename');
      final sink = targetFile.openWrite();
      final pdfSignature = <int>[];

      try {
        await for (final chunk in response.stream) {
          if (pdfSignature.length < 5) {
            pdfSignature.addAll(chunk.take(5 - pdfSignature.length));
          }
          downloaded += chunk.length;
          sink.add(chunk);
          if (contentLength > 0 && onProgress != null) {
            onProgress((downloaded / contentLength).clamp(0.0, 1.0));
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (pdfSignature.length < 5 ||
          pdfSignature[0] != 0x25 ||
          pdfSignature[1] != 0x50 ||
          pdfSignature[2] != 0x44 ||
          pdfSignature[3] != 0x46 ||
          pdfSignature[4] != 0x2D) {
        await targetFile.delete();
        throw const ApiException(
          statusCode: 422,
          message: 'Berkas yang diunduh bukan PDF yang valid.',
        );
      }

      return targetFile;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi terputus saat mengunduh. Silakan coba lagi.',
      );
    } finally {
      client.close();
    }
  }

  static String _safePdfFilename(String filename, int attachmentId) {
    var safeFilename = filename.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    if (safeFilename.isEmpty || safeFilename == '.' || safeFilename == '..') {
      safeFilename = 'attachment_$attachmentId';
    }
    if (!safeFilename.toLowerCase().endsWith('.pdf')) {
      safeFilename = '$safeFilename.pdf';
    }
    return safeFilename;
  }

  static void dispose() {
    _debounceTimer?.cancel();
    _downloadClient?.close();
  }
}
