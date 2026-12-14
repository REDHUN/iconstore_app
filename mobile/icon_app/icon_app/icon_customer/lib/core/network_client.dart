import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

final networkClient = _createClient();

void _logResponse(Response<dynamic> response) {
  final path = response.requestOptions.uri.path;
  debugPrint('[Dio] ${response.statusCode} $path');
  final type = response.headers.value(Headers.contentTypeHeader) ?? '';
  final data = response.data;
  if (data is! List<int> || data.isEmpty) return;
  if (!type.contains('json') &&
      !type.startsWith('text/') &&
      !(type.isEmpty && path.contains('/api/v1/')))
    return;
  final text = utf8.decode(data, allowMalformed: true);
  try {
    final json = jsonDecode(
      text,
      reviver: (key, value) {
        if (key is String &&
            RegExp(
              r'token|password|secret|authorization|^otp$',
              caseSensitive: false,
            ).hasMatch(key))
          return '[redacted]';
        return value;
      },
    );
    debugPrint(const JsonEncoder.withIndent('  ').convert(json));
  } on FormatException {
    debugPrint(text);
  }
}

Dio _createClient() {
  final client = Dio();
  if (kDebugMode) {
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          debugPrint('[Dio] ${options.method} ${options.uri.path}');
          handler.next(options);
        },
        onResponse: (response, handler) {
          _logResponse(response);
          handler.next(response);
        },
        onError: (error, handler) {
          final response = error.response;
          if (response != null) _logResponse(response);
          debugPrint(
            '[Dio] ${error.type.name} ${error.requestOptions.uri.path}',
          );
          handler.next(error);
        },
      ),
    );
  }
  return client;
}
