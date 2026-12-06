import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

class ApiException implements Exception {
  final String message;
  final String code;
  final int status;
  ApiException(this.message, {this.code = 'error', this.status = 0});
  bool get isUnauthorized => status == 401;
  @override
  String toString() => message;
}

/// Thin client for the iCON Odoo REST API (/api/v1).
class Api {
  Api._();
  static final Api instance = Api._();

  String baseUrl = kDefaultApiUrl;
  String? token;
  void Function()? onUnauthorized;

  static const _kUrl = 'icon_api_url';
  static const _kToken = 'icon_token';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_kUrl) ?? kDefaultApiUrl;
    token = prefs.getString(_kToken);
  }

  Future<void> setBaseUrl(String url) async {
    baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    (await SharedPreferences.getInstance()).setString(_kUrl, baseUrl);
  }

  Future<void> setToken(String? value) async {
    token = value;
    final prefs = await SharedPreferences.getInstance();
    value == null ? prefs.remove(_kToken) : prefs.setString(_kToken, value);
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final q = query?.map((k, v) => MapEntry(k, '$v'))
      ?..removeWhere((k, v) => v == 'null' || v.isEmpty);
    return Uri.parse(
      '$baseUrl/api/v1$path',
    ).replace(queryParameters: (q == null || q.isEmpty) ? null : q);
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<dynamic> get(String path, [Map<String, dynamic>? query]) =>
      _send(() => http.get(_uri(path, query), headers: _headers));

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _send(
    () =>
        http.post(_uri(path), headers: _headers, body: jsonEncode(body ?? {})),
  );

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) => _send(
    () => http.put(_uri(path), headers: _headers, body: jsonEncode(body ?? {})),
  );

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response resp;
    try {
      resp = await request().timeout(const Duration(seconds: 25));
    } catch (_) {
      throw ApiException(
        'Cannot reach the iCON server. Check your internet connection.',
        code: 'network',
      );
    }
    Map<String, dynamic> body;
    try {
      body = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'Unexpected server response (${resp.statusCode}).',
        status: resp.statusCode,
      );
    }
    if (body['ok'] == true) return body['data'];
    final err = (body['error'] ?? {}) as Map<String, dynamic>;
    final ex = ApiException(
      err['message']?.toString() ?? 'Something went wrong',
      code: err['code']?.toString() ?? 'error',
      status: resp.statusCode,
    );
    if (ex.isUnauthorized && token != null) onUnauthorized?.call();
    throw ex;
  }
}
