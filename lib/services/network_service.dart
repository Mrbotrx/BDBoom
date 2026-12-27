import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class NetworkException implements Exception {
  const NetworkException(this.userMessage, {this.statusCode});

  final String userMessage;
  final int? statusCode;

  @override
  String toString() => userMessage;
}

class NetworkService {
  NetworkService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String> fetchText(
    Uri uri, {
    Duration timeout = const Duration(seconds: 20),
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _client
          .get(
            uri,
            headers: {
              'Accept': '*/*',
              'User-Agent': 'BDBoom/1.0.0 (Android)',
              ...?headers,
            },
          )
          .timeout(timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return utf8.decode(response.bodyBytes, allowMalformed: true);
      }

      throw NetworkException(
        'Content server returned an error (HTTP ${response.statusCode}). Please try again.',
        statusCode: response.statusCode,
      );
    } on SocketException {
      throw const NetworkException(
        'No internet connection detected. Please check your Wi-Fi or mobile data.',
      );
    } on TimeoutException {
      throw const NetworkException(
        'Connection timed out due to a slow network. Please retry.',
      );
    } on HttpException {
      throw const NetworkException(
        'Unable to reach the entertainment server right now.',
      );
    } on FormatException {
      throw const NetworkException(
        'Received an invalid response from the server.',
      );
    }
  }

  Future<Map<String, dynamic>> fetchJson(
    Uri uri, {
    Duration timeout = const Duration(seconds: 15),
    Map<String, String>? headers,
  }) async {
    final text = await fetchText(uri, timeout: timeout, headers: headers);
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const NetworkException('Unexpected data format received.');
  }

  void dispose() {
    _client.close();
  }
}
