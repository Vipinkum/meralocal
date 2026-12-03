import 'dart:convert';

import 'package:http/http.dart' as http;

/// Override at build time: flutter run --dart-define=API_BASE=https://your-domain.com/api/v1
/// 10.0.2.2 reaches the host machine from the Android emulator.
const String kApiBase = String.fromEnvironment('API_BASE', defaultValue: 'http://10.0.2.2:8000/api/v1');

class ApiException implements Exception {
  ApiException(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(this._token);

  final String? Function() _token;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$kApiBase$path').replace(queryParameters: query);

  Map<String, String> get _headers {
    final token = _token();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    return _handle(await http.get(_uri(path, query), headers: _headers).timeout(const Duration(seconds: 60)));
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    return _handle(await http
        .post(_uri(path), headers: _headers, body: jsonEncode(body ?? {}))
        .timeout(const Duration(seconds: 60)));
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    return _handle(
        await http.put(_uri(path), headers: _headers, body: jsonEncode(body)).timeout(const Duration(seconds: 60)));
  }

  dynamic _handle(http.Response r) {
    dynamic body;
    if (r.body.isNotEmpty) {
      try {
        body = jsonDecode(r.body);
      } catch (_) {
        body = null;
      }
    }

    if (r.statusCode >= 200 && r.statusCode < 300) return body;

    var message = 'Something went wrong (${r.statusCode}).';
    if (body is Map) {
      if (body['message'] is String) message = body['message'] as String;
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) message = first.first.toString();
      }
    }
    throw ApiException(r.statusCode, message);
  }
}
