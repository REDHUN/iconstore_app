import 'package:flutter/material.dart';

import '../../state/auth_state.dart';
import 'login_input.dart';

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
  bool _numberShort = false;
  String _numberSeen = '';

  LoginViewModel(this._auth) {
    phoneController.addListener(_numberChanged);
  }

  bool get otpSent => _otpSent;
  bool get busy => _busy;
  String? get devCode => _devCode;
  Object? get error => _error;

  /// The ten digits, without the space they are shown with.
  String get phone => mobileDigits(phoneController.text);

  /// Whether a code was asked for with too few digits. It goes as soon as the
  /// number changes.
  bool get numberShort => _numberShort;

  void _numberChanged() {
    // Also told when only the cursor moves.
    if (phoneController.text == _numberSeen) return;
    _numberSeen = phoneController.text;
    if (!_numberShort) return;
    _numberShort = false;
    notifyListeners();
  }

  Future<bool> sendOtp() async {
    _error = null;
    if (!isWholeMobile(phone)) {
      _numberShort = true;
      notifyListeners();
      return false;
    }
    _busy = true;
    notifyListeners();
    try {
      final res = await _auth.requestOtp(phone);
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
        phone,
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
    _devCode = null;
    _error = null;
    codeController.clear();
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
