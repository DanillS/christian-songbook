import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException(${statusCode ?? '-'}): $message';
}

/// Thin client for the Cloudflare Workers API.
///
/// The app is offline-first: this client is optional and every call fails
/// gracefully when the server is unreachable.
class ApiClient {
  ApiClient({required String baseUrl, http.Client? client})
      : baseUrl = _normalizeBaseUrl(baseUrl),
        _client = client ?? http.Client();

  /// Accepts `host:port` as well as a full URL, so “10.0.2.2:8787” works.
  static String _normalizeBaseUrl(String value) {
    var normalized = value.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalized.isNotEmpty &&
        !RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(normalized)) {
      normalized = 'http://$normalized';
    }
    return normalized;
  }

  final String baseUrl;
  final http.Client _client;
  String? token;
  String? userId;

  static const Duration _timeout = Duration(seconds: 8);

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query);

  Map<String, String> _headers({bool auth = true}) => {
        'Content-Type': 'application/json',
        if (auth && token != null) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> _decode(http.Response response) async {
    if (response.statusCode >= 400) {
      throw ApiException(response.body, statusCode: response.statusCode);
    }
    if (response.body.isEmpty) return const {};
    final decoded = jsonDecode(response.body);
    return decoded is Map<String, dynamic> ? decoded : const {};
  }

  Future<bool> health() async {
    try {
      final response = await _client.get(_uri('/health')).timeout(_timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<void> signInAnonymously(String deviceId) async {
    final response = await _client
        .post(
          _uri('/auth/anonymous'),
          headers: _headers(auth: false),
          body: jsonEncode({'deviceId': deviceId}),
        )
        .timeout(_timeout);
    final data = await _decode(response);
    token = data['token'] as String?;
    userId = data['userId'] as String?;
    if (token == null) {
      throw ApiException('Сервер не вернул токен',
          statusCode: response.statusCode);
    }
  }

  Future<void> addFavorite(int songId) async {
    if (token == null) throw ApiException('Требуется вход');
    final response = await _client
        .post(
          _uri('/favorites'),
          headers: _headers(),
          body: jsonEncode({'songId': songId}),
        )
        .timeout(_timeout);
    await _decode(response);
  }

  Future<void> removeFavorite(int songId) async {
    if (token == null) throw ApiException('Требуется вход');
    final response = await _client
        .delete(_uri('/favorites/$songId'), headers: _headers())
        .timeout(_timeout);
    await _decode(response);
  }

  Future<String> createCollection({
    required String title,
    required List<Map<String, Object?>> items,
  }) async {
    if (token == null) throw ApiException('Требуется вход');
    final response = await _client
        .post(
          _uri('/collections'),
          headers: _headers(),
          body: jsonEncode({'title': title, 'items': items}),
        )
        .timeout(_timeout);
    final data = await _decode(response);
    return data['id'] as String? ?? '';
  }

  Future<String> submit({
    required String type,
    required Map<String, dynamic> payload,
  }) async {
    if (token == null) throw ApiException('Требуется вход');
    final response = await _client
        .post(
          _uri('/submissions'),
          headers: _headers(),
          body: jsonEncode({'type': type, 'payload': payload}),
        )
        .timeout(_timeout);
    final data = await _decode(response);
    return data['id'] as String? ?? '';
  }

  Future<List<Map<String, dynamic>>> mySubmissions() async {
    if (token == null) throw ApiException('Требуется вход');
    final response = await _client
        .get(_uri('/submissions/mine'), headers: _headers())
        .timeout(_timeout);
    final data = await _decode(response);
    final items = data['items'];
    if (items is List) return items.cast<Map<String, dynamic>>();
    return const [];
  }

  Future<Map<String, dynamic>?> sync({int since = 0}) async {
    if (token == null) throw ApiException('Требуется вход');
    final response = await _client
        .get(_uri('/sync', {'since': '$since'}), headers: _headers())
        .timeout(_timeout);
    return _decode(response);
  }

  void close() => _client.close();
}
