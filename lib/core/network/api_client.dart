import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Thin HTTP wrapper shared by all remote data sources.
///
/// Adds a default timeout and converts transport-level errors into typed
/// [ApiClientException]s so upper layers can map them to domain failures
/// without ever touching `dart:io` or `package:http` types.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 4),
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;

  /// Default per-request timeout — ESP32s on Wi-Fi answer in tens of
  /// milliseconds, so four seconds already means "node is gone".
  final Duration timeout;

  /// Performs a GET, enforcing [timeout] and normalising transport errors.
  Future<http.Response> get(Uri url) async {
    try {
      return await _http.get(url).timeout(timeout);
    } on TimeoutException {
      throw ApiClientException(
        message: 'Request to $url timed out after ${timeout.inSeconds}s',
        kind: ApiClientExceptionKind.timeout,
        url: url.toString(),
      );
    } on SocketException catch (e) {
      throw ApiClientException(
        message: e.message.isEmpty
            ? 'Socket error contacting $url'
            : e.message,
        kind: ApiClientExceptionKind.unreachable,
        url: url.toString(),
      );
    } on http.ClientException catch (e) {
      throw ApiClientException(
        message: e.message,
        kind: ApiClientExceptionKind.unreachable,
        url: url.toString(),
      );
    } on IOException catch (e) {
      // e.g. HttpException ("connection closed before full header")
      throw ApiClientException(
        message: e.toString(),
        kind: ApiClientExceptionKind.unreachable,
        url: url.toString(),
      );
    }
  }

  void close() => _http.close();
}

enum ApiClientExceptionKind { timeout, unreachable }

class ApiClientException implements Exception {
  const ApiClientException({
    required this.message,
    required this.kind,
    required this.url,
  });

  final String message;
  final ApiClientExceptionKind kind;
  final String url;

  @override
  String toString() => 'ApiClientException(${kind.name}): $message';
}
