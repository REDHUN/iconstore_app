import 'package:flutter/material.dart';

import '../../state/auth_state.dart';

/// ViewModel handling OTP request, OTP verification, and staff login flows.
class LoginViewModel extends ChangeNotifier {
  final AuthState _auth;

  final TextEditingController phoneController = TextEditingController();
  final TextEditingController codeController = TextEditingController();
  final TextEditingController nameController = TextEditingController();

  bool _otpSent = false;
  bool _busy = false;
  String? _devCode;
  Object? _error;

  LoginViewModel(this._auth);

  bool get otpSent => _otpSent;
  bool get busy => _busy;
  String? get devCode => _devCode;
  Object? get error => _error;
  String get phone => phoneController.text;

  Future<bool> sendOtp() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _auth.requestOtp(phoneController.text);
      _otpSent = true;
      _devCode = res['dev_code']?.toString();
      return true;
    } catch (e) {
      _error = e;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<({bool success, bool isStaff})> verifyOtp() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final trimmedName = nameController.text.trim();
      await _auth.verifyOtp(
        phoneController.text,
        codeController.text,
        name: trimmedName.isEmpty ? null : trimmedName,
      );
      return (success: true, isStaff: _auth.isStaff);
    } catch (e) {
      _error = e;
      return (success: false, isStaff: false);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> staffPasswordLogin(String login, String password) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _auth.staffLogin(login, password);
      return true;
    } catch (e) {
      _error = e;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void changeNumber() {
    _otpSent = false;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    phoneController.dispose();
    codeController.dispose();
    nameController.dispose();
    super.dispose();
  }
}
