import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../pages/login_page.dart';
import 'auth_service.dart';

/// Global navigator key untuk redirect 401 dari mana saja.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, dynamic>? errors;
  const ApiException({
    required this.statusCode,
    required this.message,
    this.errors,
  });

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiService {
  static const Duration _timeout = Duration(seconds: 15);

  static Map<String, String> _buildHeaders({String? token}) {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> _handleResponse(
    http.Response resp, {
    bool redirectOnUnauthorized = true,
  }) async {
    Map<String, dynamic> body;
    try {
      body = jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (_) {
      body = {};
    }

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return body;
    }

    // Utamakan message di body
    final msg =
        body['message'] as String? ??
        body['error'] as String? ??
        'Terjadi kesalahan pada server (${resp.statusCode}).';
    final errors = body['errors'] as Map<String, dynamic>?;

    // Handle 401 secara global: hapus token & arahkan ke login
    if (resp.statusCode == 401 && redirectOnUnauthorized) {
      _redirectToLogin();
    }

    throw ApiException(
      statusCode: resp.statusCode,
      message: msg,
      errors: errors,
    );
  }

  static bool _isRedirecting = false;

  static void _redirectToLogin() {
    if (_isRedirecting) return;
    _isRedirecting = true;

    // Bersihkan sesi lokal terlebih dahulu agar tidak terjadi infinite loop 401
    AuthService.clearLocalSession()
        .then((_) {
          navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginPage()),
            (route) => false,
          );
          _isRedirecting = false;
        })
        .catchError((_) {
          _isRedirecting = false;
        });
  }

  static Future<Map<String, dynamic>> get(
    String endpoint, {
    String? token,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    try {
      final resp = await http
          .get(uri, headers: _buildHeaders(token: token))
          .timeout(_timeout);
      return await _handleResponse(resp);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message:
            'Koneksi timeout. Periksa internet atau pastikan server menyala.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Pastikan backend sedang berjalan.',
      );
    }
  }

  static Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    bool redirectOnUnauthorized = true,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    try {
      final resp = await http
          .post(
            uri,
            headers: _buildHeaders(token: token),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_timeout);
      return await _handleResponse(
        resp,
        redirectOnUnauthorized: redirectOnUnauthorized,
      );
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message:
            'Koneksi timeout. Periksa internet atau pastikan server menyala.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Pastikan backend sedang berjalan.',
      );
    }
  }

  static Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    try {
      final resp = await http
          .put(
            uri,
            headers: _buildHeaders(token: token),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_timeout);
      return await _handleResponse(resp);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message:
            'Koneksi timeout. Periksa internet atau pastikan server menyala.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Pastikan backend sedang berjalan.',
      );
    }
  }

  static Future<Map<String, dynamic>> postMultipart(
    String endpoint, {
    Map<String, String>? fields,
    List<int>? fileBytes,
    String? filename,
    String? fileKey,
    String? token,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    final request = http.MultipartRequest('POST', uri);

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json';

    if (fields != null) request.fields.addAll(fields);
    if (fileBytes != null && fileKey != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          fileKey,
          fileBytes,
          filename: filename ?? 'profile_photo.jpg',
        ),
      );
    }

    try {
      final streamedResponse = await request.send().timeout(_timeout);
      final resp = await http.Response.fromStream(streamedResponse);
      return await _handleResponse(resp);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message:
            'Koneksi timeout. Periksa internet atau pastikan server menyala.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Pastikan backend sedang berjalan.',
      );
    }
  }
}
