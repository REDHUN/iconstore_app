import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/repositories/auth_repository.dart';
import 'package:icon_customer/services/api_service.dart';
import 'package:icon_customer/services/auth_service.dart';
import 'package:icon_customer/services/preferences_service.dart';
import 'package:icon_customer/state/auth_state.dart';

class _Api implements ApiService {
  final posted = <String>[];
  @override
  String? token = 'a';
  Object? error;

  @override
  bool get hasToken => token != null;
  @override
  Future<void> setToken(String? value) async => token = value;
  @override
  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    posted.add(path);
    if (error case final error?) throw error;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Prefs implements PreferencesService {
  @override
  Future<void> clearAuthRole() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Api api;
  late AuthState auth;
  setUp(() {
    api = _Api();
    auth = AuthState(AuthRepository(AuthService(api), api, _Prefs()))
      ..user = {'id': 1};
  });

  test('a deleted account is logged out', () async {
    await auth.deleteAccount();
    expect(api.posted, ['/me/delete']);
    expect(auth.loggedIn, isFalse);
    expect(auth.user, isNull);
  });

  test('a refusal leaves the customer logged in', () async {
    api.error = ApiException('This is not finished yet: S00042.');
    await expectLater(auth.deleteAccount(), throwsA(isA<ApiException>()));
    expect(auth.loggedIn, isTrue);
    expect(auth.user, {'id': 1});
  });
}
