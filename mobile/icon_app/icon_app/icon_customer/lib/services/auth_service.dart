import 'api_service.dart';

/// Remote authentication and profile endpoints.
class AuthService {
  final ApiService _api;
  AuthService(this._api);

  Future<Map<String, dynamic>> fetchSession() async =>
      Map<String, dynamic>.from(await _api.get('/session') as Map);

  Future<Map<String, dynamic>> requestOtp(String phone) async =>
      Map<String, dynamic>.from(
        await _api.post('/auth/otp/request', {'phone': phone}) as Map,
      );

  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String code,
    String? name,
  }) async => Map<String, dynamic>.from(
    await _api.post('/auth/otp/verify', {
          'phone': phone,
          'code': code,
          'name': name,
          'device_name': 'iCON Android app',
          'platform': 'android',
        })
        as Map,
  );

  /// [idToken] is the proof from Firebase of a customer's Google account.
  Future<Map<String, dynamic>> googleLogin(String idToken) async =>
      Map<String, dynamic>.from(
        await _api.post('/auth/google', {
              'id_token': idToken,
              'device_name': 'iCON Android app',
              'platform': 'android',
            })
            as Map,
      );

  Future<Map<String, dynamic>> staffLogin({
    required String login,
    required String password,
  }) async => Map<String, dynamic>.from(
    await _api.post('/staff/login', {
          'login': login,
          'password': password,
          'device_name': 'iCON Android app',
          'platform': 'android',
        })
        as Map,
  );

  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> values,
  ) async => Map<String, dynamic>.from(await _api.put('/me', values) as Map);

  Future<void> registerDevice({
    String? pushToken,
    required String platform,
  }) async {
    await _api.post('/devices', {
      'push_token': pushToken,
      'platform': platform,
    });
  }

  Future<void> logout() => _api.post('/auth/logout');

  /// Deletes the account of this customer on the server, for good.
  Future<void> deleteAccount() => _api.post('/me/delete');
}
