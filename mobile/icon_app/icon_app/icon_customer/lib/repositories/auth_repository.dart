import 'package:flutter/foundation.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/google_login.dart';
import '../services/preferences_service.dart';
import '../services/push_notification_service.dart';

/// Repository coordinating authentication state persistence, session validation,
/// Google/OTP/staff sign-in and profile updates.
class AuthRepository {
  final AuthService _auth;
  final ApiService _api;
  final PreferencesService _prefs;
  final PushNotificationService? _push;
  final GoogleLogin? _google;

  AuthRepository(
    this._auth,
    this._api,
    this._prefs, [
    this._push,
    this._google,
  ]);

  /// The ways a customer can log in with this build.
  ///
  /// Google is set up for Android only. Codes by SMS are off there, until the
  /// shop has an SMS service: then build with `--dart-define=SMS_LOGIN=true`,
  /// and set `icon_mobile_api.sms_login` to 1 in Odoo.
  bool get googleOn =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get smsOn => !googleOn || const bool.fromEnvironment('SMS_LOGIN');

  bool get hasToken => _api.hasToken;
  String get baseUrl => _api.baseUrl;

  void setOnUnauthorized(VoidCallback? callback) =>
      _api.setOnUnauthorized(callback);

  Future<void> initializeApi() => _api.load();
  Future<void> setBaseUrl(String url) => _api.setBaseUrl(url);

  Future<String> storedRole() => _prefs.authRole();
  Future<void> saveRole(String role) => _prefs.setAuthRole(role);
  Future<void> clearRole() => _prefs.clearAuthRole();

  Future<Map<String, dynamic>> fetchSession() => _auth.fetchSession();

  Future<void> saveToken(String? token) => _api.setToken(token);

  Future<Map<String, dynamic>> requestOtp(String phone) =>
      _auth.requestOtp(phone);

  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String code,
    String? name,
  }) => _auth.verifyOtp(phone: phone, code: code, name: name);

  /// Null when the customer closed the list of Google accounts.
  Future<Map<String, dynamic>?> googleLogin() async {
    final proof = await _google?.proof();
    return proof == null ? null : _auth.googleLogin(proof);
  }

  Future<Map<String, dynamic>> staffLogin({
    required String login,
    required String password,
  }) => _auth.staffLogin(login: login, password: password);

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> values) =>
      _auth.updateProfile(values);

  Future<void> syncPushToken() => _push?.syncToken() ?? Future.value();

  Future<void> logout() async {
    await _push?.clearToken();
    try {
      await _auth.logout();
    } catch (_) {}
    await _api.setToken(null);
    await _prefs.clearAuthRole();
  }

  /// When the server says no, such as for an order that is on its way, the
  /// customer stays logged in.
  Future<void> deleteAccount() async {
    await _auth.deleteAccount();
    await _api.setToken(null);
    await _prefs.clearAuthRole();
    // The server has forgotten this phone already; now the app does too.
    await _push?.clearToken();
  }
}
