import 'dart:convert';

import 'package:http/http.dart' as http;

class LanClientService {
  LanClientService({
    required this.masterIp,
    required this.masterPort,
    required this.sharedToken,
    this.role = 'ADMIN',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final String masterIp;
  final int masterPort;
  final String sharedToken;
  final String role;
  final http.Client _httpClient;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.http('$masterIp:$masterPort', path, query);

  Map<String, String> get _headers => {
    'x-electradesk-token': sharedToken,
    'x-electradesk-role': role,
    'content-type': 'application/json',
  };

  Future<bool> ping() async {
    try {
      final response = await _httpClient
          .get(_uri('/api/v1/health'))
          .timeout(const Duration(seconds: 2));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> validateToken() async {
    try {
      final response = await _httpClient
          .post(_uri('/api/v1/auth/validate'), headers: _headers)
          .timeout(const Duration(seconds: 2));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getObject(
    String path, {
    Map<String, String>? query,
  }) async {
    final response = await _httpClient.get(
      _uri(path, query),
      headers: _headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    final decoded = jsonDecode(response.body);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  Future<List<Map<String, dynamic>>> getItems(
    String path, {
    Map<String, String>? query,
  }) async {
    final response = await _httpClient.get(
      _uri(path, query),
      headers: _headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) return [];
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) return [];
    final items = decoded['items'];
    if (items is! List) return [];
    return items
        .whereType<Map>()
        .map((e) => e.map((k, v) => MapEntry(k.toString(), v)))
        .toList();
  }

  Future<int?> postObject(String path, Map<String, dynamic> body) async {
    final response = await _httpClient.post(
      _uri(path),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return (decoded['id'] as num?)?.toInt();
    }
    return null;
  }

  Future<Map<String, dynamic>?> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _httpClient.post(
      _uri(path),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    final decoded = jsonDecode(response.body);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  Future<bool> putObject(String path, Map<String, dynamic> body) async {
    final response = await _httpClient.put(
      _uri(path),
      headers: _headers,
      body: jsonEncode(body),
    );
    return response.statusCode >= 200 && response.statusCode < 300;
  }

  Future<bool> deleteObject(String path) async {
    final response = await _httpClient.delete(_uri(path), headers: _headers);
    return response.statusCode >= 200 && response.statusCode < 300;
  }

  void dispose() {
    _httpClient.close();
  }
}
