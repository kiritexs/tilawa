import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:tilawa/core/errors/failure.dart';

/// The app's only HTTP path: one timeout, one decode, one mapping from
/// transport errors and status codes to [Failure].
class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  Future<Map<String, dynamic>> getJson(
    String path, [
    Map<String, String>? query,
  ]) => _get<Map<String, dynamic>>(path, query);

  Future<T> _get<T>(String path, Map<String, String>? query) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const UnreachableFailure();
    } on IOException {
      // Sockets, TLS/handshake and HTTP protocol errors alike.
      throw const UnreachableFailure();
    } on http.ClientException {
      throw const UnreachableFailure();
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ServerFailure(res.statusCode);
    }
    try {
      return jsonDecode(utf8.decode(res.bodyBytes)) as T;
    } catch (e) {
      throw BadResponseFailure('$path: $e');
    }
  }
}
