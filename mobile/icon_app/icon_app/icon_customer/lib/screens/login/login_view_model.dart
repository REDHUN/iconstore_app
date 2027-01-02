import 'package:flutter/material.dart';

import '../../state/auth_state.dart';
import 'login_input.dart';

/// What the panel of the login page asks for.
enum LoginStep { start, code, phone }

/// ViewModel handling the Google, OTP and staff login flows, and the mobile
/// number of a customer who came with Google.
class LoginViewModel extends ChangeNotifier {
  final AuthState _auth;

  final TextEditingController phoneController = TextEditingController();
  final TextEditingController codeController = TextEditingController();
  final TextEditingController nameController = TextEditingController();

  LoginStep _step = LoginStep.start;
  bool _busy = false;
  bool _googleBusy = false;
  String? _devCode;
  Object? _error;
  bool _numberShort = false;
  String _numberSeen = '';

  LoginViewModel(this._auth) {
    phoneController.addListener(_numberChanged);
    // Logged in before, and gone without giving a number.
    if (_auth.needsPhone) _step = LoginStep.phone;
  }

  bool get googleOn => _auth.googleOn;
  bool get smsOn => _auth.smsOn;
  LoginStep get step => _step;

  bool get otpSent => _step == LoginStep.code;
  bool get busy => _busy;
  bool get googleBusy => _googleBusy;
  String? get devCode => _devCode;
  Object? get error => _error;

  /// The ten digits, without the space they are shown with.
  String get phone => mobileDigits(phoneController.text);

  /// Whether the number was sent off with too few digits. It goes as soon as the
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

  /// Says so when the number is too short to be sent.
  bool _numberIsWhole() {
    _error = null;
    if (isWholeMobile(phone)) return true;
    _numberShort = true;
    notifyListeners();
    return false;
  }

  /// True when the customer is logged in. They may still have a number to give:
  /// then [step] is [LoginStep.phone].
  Future<bool> googleLogin() async {
    _busy = _googleBusy = true;
    _error = null;
    notifyListeners();
    try {
      final done = await _auth.googleLogin();
      if (_auth.needsPhone) _step = LoginStep.phone;
      return done;
    } catch (e) {
      _error = e;
      return false;
    } finally {
      _busy = _googleBusy = false;
      notifyListeners();
    }
  }

  Future<bool> savePhone() async {
    if (!_numberIsWhole()) return false;
    _busy = true;
    notifyListeners();
    try {
      await _auth.updateProfile({'phone': phone});
      return true;
    } catch (e) {
      _error = e;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Back to the start, for who picked the wrong Google account.
  Future<void> leave() async {
    _busy = true;
    notifyListeners();
    await _auth.logout();
    phoneController.clear();
    _step = LoginStep.start;
    _error = null;
    _busy = false;
    notifyListeners();
  }

  Future<bool> sendOtp() async {
    if (!_numberIsWhole()) return false;
    _busy = true;
    notifyListeners();
    try {
      final res = await _auth.requestOtp(phone);
      _step = LoginStep.code;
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
    _step = LoginStep.start;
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
