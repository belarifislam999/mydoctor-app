import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('${AppConstants.baseUrl}$normalizedPath').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final response = await _client.post(
      _uri(path),
      headers: _headers(token),
      body: jsonEncode(body ?? <String, dynamic>{}),
    );
    return _decode(response);
  }

  Future<List<dynamic>> getList(
    String path, {
    Map<String, String>? query,
    String? token,
  }) async {
    final response = await _client.get(_uri(path, query), headers: _headers(token));
    final decoded = _decode(response);
    if (decoded['data'] is List<dynamic>) {
      return decoded['data'] as List<dynamic>;
    }
    throw ApiException(decoded['message'] as String? ?? 'Unexpected response format');
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
    String? token,
  }) async {
    final response = await _client.get(_uri(path, query), headers: _headers(token));
    return _decode(response);
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final response = await _client.put(
      _uri(path),
      headers: _headers(token),
      body: jsonEncode(body ?? <String, dynamic>{}),
    );
    return _decode(response);
  }

  Map<String, String> _headers(String? token) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
      };

  Map<String, dynamic> _decode(http.Response response) {
    final raw = utf8.decode(response.bodyBytes).trim();
    dynamic body;
    if (raw.isNotEmpty) {
      try {
        body = jsonDecode(raw);
      } catch (_) {
        body = raw;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body is Map<String, dynamic>) return body;
      if (body is List<dynamic>) return {'data': body};
      return {'data': body};
    }

    if (body is Map<String, dynamic>) {
      final message = body['detail'] ?? body['message'] ?? body['error'];
      if (message is String && message.isNotEmpty) {
        throw ApiException(message);
      }
      for (final value in body.values) {
        if (value is String && value.isNotEmpty) {
          throw ApiException(value);
        }
        if (value is List && value.isNotEmpty) {
          throw ApiException(value.first.toString());
        }
      }
    }

    throw ApiException(raw.isEmpty ? 'Unexpected server error.' : raw);
  }
}

class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
