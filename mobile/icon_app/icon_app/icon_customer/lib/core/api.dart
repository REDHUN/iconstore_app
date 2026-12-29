import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'network_client.dart';

class ApiException implements Exception {
  /// For an answer that has no words of its own. What it was is of no use to a
  /// customer.
  static const ourFault =
      'Our end had a problem. Give it another try in a moment.';

  final String message;
  final String code;
  final int status;
  ApiException(this.message, {this.code = 'error', this.status = 0});
  bool get isUnauthorized => status == 401;

  /// Whether [error] is a server that could not be reached, and not one that
  /// answered with an error.
  static bool isOffline(Object? error) =>
      error is ApiException && error.code == 'network';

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
      _send('GET', _uri(path, query));

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _send('POST', _uri(path), body ?? {});

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) =>
      _send('PUT', _uri(path), body ?? {});

  Future<dynamic> _send(
    String method,
    Uri uri, [
    Map<String, dynamic>? data,
  ]) async {
    Response<List<int>> resp;
    try {
      resp = await networkClient
          .requestUri<List<int>>(
            uri,
            data: data,
            options: Options(
              method: method,
              headers: _headers,
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            ),
          )
          .timeout(const Duration(seconds: 25));
    } catch (_) {
      throw ApiException(
        'Cannot reach the iCON server. Check your internet connection.',
        code: 'network',
      );
    }
    Map<String, dynamic> body;
    try {
      body = jsonDecode(utf8.decode(resp.data!)) as Map<String, dynamic>;
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Unexpected server response (${resp.statusCode}).');
      }
      throw ApiException(ApiException.ourFault, status: resp.statusCode ?? 0);
    }
    if (body['ok'] == true) return body['data'];
    final error = body['error'];
    final err = error is Map ? error : const {};
    final message = err['message']?.toString() ?? '';
    final ex = ApiException(
      message.isEmpty ? ApiException.ourFault : message,
      code: err['code']?.toString() ?? 'error',
      status: resp.statusCode ?? 0,
    );
    if (ex.isUnauthorized && token != null) onUnauthorized?.call();
    throw ex;
  }
}
