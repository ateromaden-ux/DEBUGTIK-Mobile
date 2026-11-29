import 'dart:async';
import 'dart:convert';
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
  static const Duration _requestTimeout = Duration(seconds: 20);
  static Timer? _debounceTimer;
  static http.Client? _downloadClient;
  static final Map<int, Uint8List> _memoryCache = {};

  /// Menyusun URI lengkap dan mencegah double /api/api
  static Uri resolveUri(String endpoint) {
    final parsedEndpoint = Uri.tryParse(endpoint);
    if (parsedEndpoint != null && parsedEndpoint.hasScheme) {
      final apiUri = Uri.parse(AppConfig.baseUrl);
      if (parsedEndpoint.scheme != 'https' ||
          parsedEndpoint.host != apiUri.host) {
        throw ArgumentError.value(
          endpoint,
          'endpoint',
          'Absolute file URLs must use the configured HTTPS host.',
        );
      }
      return parsedEndpoint;
    }
    var base = AppConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    var path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    if (base.endsWith('/api') && path.startsWith('/api/')) {
      base = base.substring(0, base.length - 4);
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
      final response = await client
          .get(
            resolveUri(endpoint),
            headers: {
              'Accept': 'image/*, application/vnd.openxmlformats-officedocument.wordprocessingml.document, application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_requestTimeout);

      if (response.statusCode >= 400) {
        _throwDownloadError(response.statusCode, response.bodyBytes);
      }

      return response.bodyBytes;
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi timeout saat mengambil berkas. Silakan coba lagi.',
      );
    } on IOException {
      throw _connectionException();
    } on http.ClientException {
      throw _connectionException();
    } finally {
      client.close();
    }
  }

  static Never _throwDownloadError(int statusCode, List<int> responseBytes) {
    String? apiMessage;
    try {
      final decoded = jsonDecode(utf8.decode(responseBytes));
      if (decoded is Map<String, dynamic> &&
          decoded['message'] is String &&
          (decoded['message'] as String).isNotEmpty) {
        apiMessage = decoded['message'] as String;
      }
    } on FormatException {
      // Binary or HTML error responses use the status-specific message below.
    }

    if (statusCode == 401) ApiService.handleUnauthorizedResponse();
    final message =
        apiMessage ??
        (statusCode == 401
            ? 'Sesi telah berakhir. Silakan login kembali.'
            : statusCode == 403
            ? 'Anda tidak memiliki izin untuk mengakses berkas ini.'
            : statusCode == 404
            ? 'Berkas materi tidak ditemukan di server.'
            : statusCode >= 500
            ? 'Server sedang mengalami gangguan. Silakan coba beberapa saat lagi.'
            : 'Gagal mengambil berkas ($statusCode).');
    throw ApiException(statusCode: statusCode, message: message);
  }

  static ApiException _connectionException() {
    return const ApiException(
      statusCode: 0,
      message: 'Tidak dapat terhubung ke server. Periksa koneksi internet.',
    );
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
      final response = await _downloadClient!
          .send(request)
          .timeout(_requestTimeout);

      if (response.statusCode >= 400) {
        final errorBytes = await response.stream.toBytes().timeout(
          _requestTimeout,
        );
        _throwDownloadError(response.statusCode, errorBytes);
      }

      final contentLength = response.contentLength ?? 0;
      final bytesBuilder = BytesBuilder(copy: false);
      int downloaded = 0;

      await for (final chunk in response.stream.timeout(_requestTimeout)) {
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
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi timeout saat mengunduh PDF. Silakan coba lagi.',
      );
    } on IOException {
      throw _connectionException();
    } on http.ClientException {
      throw _connectionException();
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
      final response = await client.send(request).timeout(_requestTimeout);
      if (response.statusCode >= 400) {
        final errorBytes = await response.stream.toBytes().timeout(
          _requestTimeout,
        );
        _throwDownloadError(response.statusCode, errorBytes);
      }

      final contentLength = response.contentLength ?? 0;
      int downloaded = 0;
      final tempDir = await getTemporaryDirectory();
      final targetFile = File('${tempDir.path}/$safeFilename');
      final sink = targetFile.openWrite();
      final pdfSignature = <int>[];

      try {
        await for (final chunk in response.stream.timeout(_requestTimeout)) {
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
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi timeout saat mengunduh berkas. Silakan coba lagi.',
      );
    } on IOException {
      throw _connectionException();
    } on http.ClientException {
      throw _connectionException();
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
