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

  /// [getJson] for an endpoint that answers with a JSON array.
  Future<List<dynamic>> getJsonList(
    String path, [
    Map<String, String>? query,
  ]) => _get<List<dynamic>>(path, query);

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

  /// Streams a file (absolute [url]) as it downloads, optionally from
  /// byte [from] to [to] (inclusive). [onTotal] receives the whole file's
  /// size from the response headers, when the server says. Errors map to
  /// [Failure] like [getJson]; the stream errors if the connection drops.
  Stream<List<int>> download(
    String url, {
    int from = 0,
    int? to,
    void Function(int total)? onTotal,
  }) async* {
    final http.StreamedResponse res;
    try {
      final req = http.Request('GET', Uri.parse(url));
      if (from > 0 || to != null) {
        req.headers['Range'] = 'bytes=$from-${to ?? ''}';
      }
      res = await _client.send(req).timeout(timeout);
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
    final range = RegExp(
      r'/(\d+)$',
    ).firstMatch(res.headers['content-range'] ?? '');
    final total = range != null
        ? int.parse(range.group(1)!)
        : (res.statusCode == 200 ? res.contentLength : null);
    if (total != null) onTotal?.call(total);
    try {
      yield* res.stream;
    } on http.ClientException {
      throw const UnreachableFailure();
    } on SocketException {
      throw const UnreachableFailure();
    }
  }
}
