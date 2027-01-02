import 'package:flutter/material.dart';

import '../../state/auth_state.dart';
import '../login/login_input.dart';

/// ViewModel managing customer profile editing form fields and submission.
class ProfileViewModel extends ChangeNotifier {
  final AuthState _auth;

  late final TextEditingController nameController;
  late final TextEditingController phoneController;
  late final TextEditingController emailController;
  late final TextEditingController streetController;
  late final TextEditingController street2Controller;
  late final TextEditingController cityController;
  late final TextEditingController zipController;

  bool _busy = false;
  Object? _error;

  ProfileViewModel(this._auth) {
    final u = _auth.user ?? {};
    String str(String key) => (u[key] is String) ? u[key] as String : '';
    nameController = TextEditingController(text: str('name'));
    phoneController = TextEditingController(
      text: mobileWords(mobileDigits(str('phone'))),
    );
    emailController = TextEditingController(text: str('email'));
    streetController = TextEditingController(text: str('street'));
    street2Controller = TextEditingController(text: str('street2'));
    cityController = TextEditingController(text: str('city'));
    zipController = TextEditingController(text: str('zip'));
  }

  /// Whether the number may be changed: not the one that a customer logs in
  /// with. An older server does not say, and there it always is that one.
  bool get canChangePhone => _auth.user?['phone_verified'] == false;

  bool get busy => _busy;
  Object? get error => _error;

  Future<bool> save() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _auth.updateProfile({
        'name': nameController.text,
        if (canChangePhone) 'phone': mobileDigits(phoneController.text),
        'email': emailController.text,
        'street': streetController.text,
        'street2': street2Controller.text,
        'city': cityController.text,
        'zip': zipController.text,
      });
      return true;
    } catch (e) {
      _error = e;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    streetController.dispose();
    street2Controller.dispose();
    cityController.dispose();
    zipController.dispose();
    super.dispose();
  }
}
