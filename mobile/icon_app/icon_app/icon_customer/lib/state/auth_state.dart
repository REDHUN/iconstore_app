import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api.dart';
import '../core/di/service_locator.dart';
import '../repositories/auth_repository.dart';

/// Login state for the single iCON app. [role] decides which screens are shown:
/// 'customer' (default, also when logged out) or 'staff'.
class AuthState extends ChangeNotifier {
  final AuthRepository _repo;

  AuthState([AuthRepository? repo]) : _repo = repo ?? resolve<AuthRepository>();

  Map<String, dynamic>? user;
  String role = 'customer';
  bool ready = false;

  bool get loggedIn => _repo.hasToken;
  bool get isStaff => loggedIn && role == 'staff';

  bool get googleOn => _repo.googleOn;
  bool get smsOn => _repo.smsOn;

  /// Where the shop is, which is also where its web pages are.
  String get serverUrl => _repo.baseUrl;

  /// Whether a customer still has to give a mobile number. Google does not know
  /// it, and the shop cannot bring or fetch a phone without one.
  bool get needsPhone {
    final user = this.user;
    return loggedIn &&
        !isStaff &&
        user != null &&
        user.containsKey('phone') &&
        '${user['phone'] ?? ''}'.trim().isEmpty;
  }

  Future<void> init() async {
    await _repo.initializeApi();
    role = await _repo.storedRole();
    _repo.setOnUnauthorized(() => _clear());
    if (loggedIn) {
      try {
        final s = await _repo.fetchSession();
        await _setSession(null, '${s['role'] ?? 'customer'}', s['user']);
      } on ApiException catch (e) {
        if (e.isUnauthorized) await _clear(notify: false);
      } catch (_) {
        // Offline: keep stored role; data screens show their own retry.
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _setSession(
    String? token,
    String newRole,
    dynamic newUser,
  ) async {
    if (token != null) await _repo.saveToken(token);
    role = newRole == 'staff' ? 'staff' : 'customer';
    user = newUser == null ? null : Map<String, dynamic>.from(newUser as Map);
    await _repo.saveRole(role);
    if (_repo.hasToken) {
      unawaited(_repo.syncPushToken());
    }
    notifyListeners();
  }

  Future<void> _clear({bool notify = true}) async {
    await _repo.saveToken(null);
    user = null;
    role = 'customer';
    await _repo.clearRole();
    if (notify) notifyListeners();
  }

  Future<Map<String, dynamic>> requestOtp(String phone) =>
      _repo.requestOtp(phone);

  /// Returns true for a new customer (no email yet).
  Future<bool> verifyOtp(String phone, String code, {String? name}) async {
    final data = await _repo.verifyOtp(phone: phone, code: code, name: name);
    await _setSession(
      data['token'] as String?,
      '${data['role'] ?? 'customer'}',
      data['user'],
    );
    return data['is_new'] == true;
  }

  /// False when the customer closed the list of Google accounts.
  Future<bool> googleLogin() async {
    final data = await _repo.googleLogin();
    if (data == null) return false;
    await _setSession(data['token'] as String?, 'customer', data['user']);
    return true;
  }

  /// Login for staff with their Odoo username and password.
  Future<void> staffLogin(String login, String password) async {
    final data = await _repo.staffLogin(
      login: login.trim(),
      password: password,
    );
    await _setSession(data['token'] as String?, 'staff', data['user']);
  }

  Future<void> updateProfile(Map<String, dynamic> values) async {
    user = await _repo.updateProfile(values);
    notifyListeners();
  }

  Future<void> logout() async {
    await _repo.logout();
    user = null;
    role = 'customer';
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _repo.deleteAccount();
    user = null;
    role = 'customer';
    notifyListeners();
  }
}
