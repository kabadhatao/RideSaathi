import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  const ApiException(this.status, this.message, {this.details});

  /// HTTP status, or 0 for network / timeout problems.
  final int status;
  final String message;
  final List<dynamic>? details;

  bool get isUnauthorized => status == 401;

  /// First field-level validation message, if the server sent any.
  String get friendly {
    final d = details;
    if (d != null && d.isNotEmpty && d.first is Map) {
      final first = d.first as Map;
      final field = first['field'];
      final msg = first['message'];
      if (msg != null) return field == null || '$field'.isEmpty ? '$msg' : '$field: $msg';
    }
    return message;
  }

  @override
  String toString() => 'ApiException($status): $message';
}

/// Thin JSON-over-HTTP client for the RideSaathi Node/PostgreSQL backend.
///
/// Persists the server URL and JWT in SharedPreferences.
class ApiClient extends ChangeNotifier {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();

  /// App-wide shared instance.
  static final ApiClient instance = ApiClient();

  static const _baseUrlKey = 'api_base_url_v1';
  static const _tokenKey = 'api_token_v1';
  static const _timeout = Duration(seconds: 15);

  final http.Client _http;

  String _baseUrl = defaultBaseUrl;
  String? _token;
  bool _loaded = false;

  /// Android emulator reaches the host machine through 10.0.2.2.
  static String get defaultBaseUrl =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:4000'
          : 'http://localhost:4000';

  String get baseUrl => _baseUrl;
  String? get token => _token;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_baseUrlKey) ?? defaultBaseUrl;
    _token = prefs.getString(_tokenKey);
    _loaded = true;
    notifyListeners();
  }

  Future<void> setBaseUrl(String url) async {
    var v = url.trim();
    while (v.endsWith('/')) {
      v = v.substring(0, v.length - 1);
    }
    if (v.isEmpty) v = defaultBaseUrl;
    if (!v.startsWith('http://') && !v.startsWith('https://')) {
      v = 'http://$v';
    }
    _baseUrl = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, v);
    notifyListeners();
  }

  Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
  }) async {
    await load();

    final cleanQuery = <String, String>{
      for (final e in (query ?? const <String, dynamic>{}).entries)
        if (e.value != null && '${e.value}'.isNotEmpty) e.key: '${e.value}',
    };
    final uri = Uri.parse('$_baseUrl$path').replace(
      queryParameters: cleanQuery.isEmpty ? null : cleanQuery,
    );
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (isLoggedIn) 'Authorization': 'Bearer $_token',
    };

    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _http.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamed);

      Map<String, dynamic> json = const {};
      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) json = decoded;
        } catch (_) {
          // non-JSON body; handled by status below
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json;
      }

      if (response.statusCode == 401 && isLoggedIn) {
        // Token expired / revoked — drop it so the UI asks to sign in again.
        await setToken(null);
      }
      throw ApiException(
        response.statusCode,
        (json['error'] as String?) ?? 'Request failed (${response.statusCode})',
        details: json['details'] as List<dynamic>?,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(0, 'Server timed out. Check the server URL.');
    } on http.ClientException catch (e) {
      throw ApiException(0, 'Cannot reach server: ${e.message}');
    } on FormatException catch (e) {
      throw ApiException(0, 'Bad server URL: ${e.message}');
    }
  }
}
