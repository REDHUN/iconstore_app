import 'package:flutter/foundation.dart';

import '../core/api.dart';

/// Thin injectable wrapper over [Api.instance] so services and repositories
/// receive their HTTP client via constructor injection rather than reaching for
/// a global singleton directly.
class ApiService {
  final Api _api;

  ApiService([Api? api]) : _api = api ?? Api.instance;

  String get baseUrl => _api.baseUrl;
  String? get token => _api.token;
  bool get hasToken => _api.token != null;

  void setOnUnauthorized(VoidCallback? callback) =>
      _api.onUnauthorized = callback;

  Future<void> load() => _api.load();
  Future<void> setBaseUrl(String url) => _api.setBaseUrl(url);
  Future<void> setToken(String? token) => _api.setToken(token);

  Future<dynamic> get(String path, [Map<String, dynamic>? query]) =>
      _api.get(path, query);
  Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _api.post(path, body);
  Future<dynamic> put(String path, [Map<String, dynamic>? body]) =>
      _api.put(path, body);
}
