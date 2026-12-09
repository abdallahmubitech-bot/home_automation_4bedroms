import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_client.dart';

/// Typed errors raised by the ESP32 remote data source.
enum Esp32DataExceptionKind { timeout, unreachable, httpError, malformed }

class Esp32DataException implements Exception {
  const Esp32DataException({
    required this.message,
    required this.kind,
    required this.nodeIp,
  });

  final String message;
  final Esp32DataExceptionKind kind;
  final String nodeIp;

  @override
  String toString() => 'Esp32DataException(${kind.name}, $nodeIp): $message';
}

/// Contract for talking to one ESP32 relay node.
abstract class Esp32RemoteDataSource {
  /// `GET http://<espNodeIp>/relay?ch=<channel>&state=<0|1>`
  Future<void> setRelayState({
    required String espNodeIp,
    required int channel,
    required bool state,
  });

  /// `GET http://<espNodeIp>/state` → `{channel: on/off}` map.
  Future<Map<int, bool>> fetchRelayStates({required String espNodeIp});
}

/// HTTP implementation backed by [ApiClient].
///
/// The parser accepts every reasonable `/state` shape so the firmware can
/// evolve without touching the app:
/// * `{"ch":[0,1,0,...]}`
/// * `{"0":1,"1":0,...}`
/// * `{"states":{"0":1,...}}` / `{"relays":[...]}`
/// * a bare JSON array
class HttpEsp32RemoteDataSource implements Esp32RemoteDataSource {
  HttpEsp32RemoteDataSource(this._client);

  final ApiClient _client;

  Uri _uri(String espNodeIp, String path, Map<String, String> query) {
    try {
      return Uri.parse('http://$espNodeIp$path')
          .replace(queryParameters: query);
    } on FormatException {
      throw Esp32DataException(
        message: 'Invalid ESP32 address: $espNodeIp',
        kind: Esp32DataExceptionKind.malformed,
        nodeIp: espNodeIp,
      );
    }
  }

  @override
  Future<void> setRelayState({
    required String espNodeIp,
    required int channel,
    required bool state,
  }) async {
    final Uri url = _uri(
      espNodeIp,
      '/relay',
      <String, String>{'ch': '$channel', 'state': state ? '1' : '0'},
    );
    final response = await _send(url, espNodeIp);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Esp32DataException(
        message: 'Relay command failed with HTTP ${response.statusCode}',
        kind: Esp32DataExceptionKind.httpError,
        nodeIp: espNodeIp,
      );
    }
  }

  @override
  Future<Map<int, bool>> fetchRelayStates({required String espNodeIp}) async {
    final Uri url = _uri(espNodeIp, '/state', const <String, String>{});
    final response = await _send(url, espNodeIp);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Esp32DataException(
        message: 'State read failed with HTTP ${response.statusCode}',
        kind: Esp32DataExceptionKind.httpError,
        nodeIp: espNodeIp,
      );
    }

    final Object? payload;
    try {
      payload = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw Esp32DataException(
        message: 'Node returned a non-JSON body',
        kind: Esp32DataExceptionKind.malformed,
        nodeIp: espNodeIp,
      );
    }

    final Map<int, bool> states = _parseStates(payload);
    if (states.isEmpty) {
      throw Esp32DataException(
        message: 'State payload contained no relay channels',
        kind: Esp32DataExceptionKind.malformed,
        nodeIp: espNodeIp,
      );
    }
    return states;
  }

  Future<http.Response> _send(Uri url, String nodeIp) async {
    try {
      return await _client.get(url);
    } on ApiClientException catch (e) {
      throw Esp32DataException(
        message: e.message,
        kind: e.kind == ApiClientExceptionKind.timeout
            ? Esp32DataExceptionKind.timeout
            : Esp32DataExceptionKind.unreachable,
        nodeIp: nodeIp,
      );
    }
  }

  Map<int, bool> _parseStates(Object? payload) {
    if (payload is List) {
      final Map<int, bool> states = <int, bool>{};
      for (int i = 0; i < payload.length; i++) {
        states[i] = _toBool(payload[i]);
      }
      return states;
    }
    if (payload is Map) {
      // Unwrap well-known envelopes.
      for (final String key in <String>['ch', 'channels', 'states', 'relays']) {
        final Object? inner = payload[key];
        if (inner is List || inner is Map) {
          final Map<int, bool> unwrapped = _parseStates(inner);
          if (unwrapped.isNotEmpty) return unwrapped;
        }
      }
      final Map<int, bool> states = <int, bool>{};
      payload.forEach((Object? key, Object? value) {
        final int? channel = int.tryParse('$key');
        if (channel != null) states[channel] = _toBool(value);
      });
      return states;
    }
    return <int, bool>{};
  }

  bool _toBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final String normalized = value.trim().toLowerCase();
      return normalized == '1' ||
          normalized == 'true' ||
          normalized == 'on';
    }
    return false;
  }
}
