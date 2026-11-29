import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
  static const Duration _timeout = Duration(seconds: 20);

  static Uri _endpointUri(String endpoint) {
    final parsedEndpoint = Uri.tryParse(endpoint);
    if (parsedEndpoint != null && parsedEndpoint.hasScheme) {
      throw ArgumentError.value(
        endpoint,
        'endpoint',
        'Must be a relative API path.',
      );
    }

    final baseUrl = AppConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$baseUrl$path');
  }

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
    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } on FormatException {
      // Handled below with a user-facing message rather than a cast error.
    }

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      if (body == null) {
        throw ApiException(
          statusCode: resp.statusCode,
          message: 'Server mengirim respons yang tidak dapat dibaca.',
        );
      }
      return body;
    }

    final responseMessage = body?['message'];
    final responseError = body?['error'];
    final msg = responseMessage is String && responseMessage.isNotEmpty
        ? responseMessage
        : responseError is String && responseError.isNotEmpty
        ? responseError
        : resp.statusCode >= 500
        ? 'Server sedang mengalami gangguan. Silakan coba beberapa saat lagi.'
        : body == null
        ? 'Server mengirim respons yang tidak dapat dibaca.'
        : 'Terjadi kesalahan pada server (${resp.statusCode}).';
    final responseErrors = body?['errors'];
    final errors = responseErrors is Map<String, dynamic>
        ? responseErrors
        : null;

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

  static void handleUnauthorizedResponse() => _redirectToLogin();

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
    final uri = _endpointUri(endpoint);
    try {
      final resp = await http
          .get(uri, headers: _buildHeaders(token: token))
          .timeout(_timeout);
      return await _handleResponse(resp);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi timeout. Periksa internet lalu coba lagi.',
      );
    } on IOException {
      throw _connectionException();
    } on http.ClientException {
      throw _connectionException();
    }
  }

  static ApiException _connectionException() {
    return const ApiException(
      statusCode: 0,
      message: 'Tidak dapat terhubung ke server. Periksa koneksi internet.',
    );
  }

  static Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    bool redirectOnUnauthorized = true,
  }) async {
    final uri = _endpointUri(endpoint);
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
        message: 'Koneksi timeout. Periksa internet lalu coba lagi.',
      );
    } on IOException {
      throw _connectionException();
    } on http.ClientException {
      throw _connectionException();
    }
  }

  static Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = _endpointUri(endpoint);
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
        message: 'Koneksi timeout. Periksa internet lalu coba lagi.',
      );
    } on IOException {
      throw _connectionException();
    } on http.ClientException {
      throw _connectionException();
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
    final uri = _endpointUri(endpoint);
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
      final resp = await http.Response.fromStream(streamedResponse)
          .timeout(_timeout);
      return await _handleResponse(resp);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi timeout. Periksa internet lalu coba lagi.',
      );
    } on IOException {
      throw _connectionException();
    } on http.ClientException {
      throw _connectionException();
    }
  }
}
