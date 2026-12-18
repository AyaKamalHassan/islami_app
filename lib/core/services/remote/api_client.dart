import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/app_backend_config.dart';

/// Raised for anything that goes wrong while talking to an API:
/// no connection, a non-200 answer, or a body that is not the JSON we expect.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => 'ApiException: $message';
}

/// Small wrapper around the `http` package so every API call in the app
/// uses the same timeout, the same error type and the same UTF-8 handling
/// (Arabic names arrive as UTF-8 and would break with a plain `body`).
class ApiClient {
  ApiClient({http.Client? client, Duration? timeout})
      : _client = client ?? http.Client(),
        _timeout = timeout ?? AppBackendConfig.apiTimeout;

  final http.Client _client;
  final Duration _timeout;

  Future<Map<String, dynamic>> getJson(String url) async {
    final uri = Uri.parse(url);
    late final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('The server took too long to answer.');
    } on Object catch (error) {
      throw ApiException('No connection: $error');
    }

    if (response.statusCode != 200) {
      throw ApiException('The server answered with ${response.statusCode}.');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiException('The server sent something that is not JSON.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('The server sent an unexpected JSON shape.');
    }
    return decoded;
  }

  void close() => _client.close();
}
