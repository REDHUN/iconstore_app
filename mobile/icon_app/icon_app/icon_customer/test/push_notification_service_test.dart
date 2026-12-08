import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/repositories/auth_repository.dart';
import 'package:icon_customer/services/api_service.dart';
import 'package:icon_customer/services/auth_service.dart';
import 'package:icon_customer/services/preferences_service.dart';
import 'package:icon_customer/services/push_notification_service.dart';

class _FakeApiService extends ApiService {
  bool _hasToken = false;
  final List<Map<String, dynamic>> posts = [];

  void setFakeToken(bool value) => _hasToken = value;

  @override
  bool get hasToken => _hasToken;

  @override
  Future<void> setToken(String? token) async {
    _hasToken = token != null && token.isNotEmpty;
  }

  @override
  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    posts.add({'path': path, 'body': body});
    return true;
  }
}

void main() {
  test('AuthService.registerDevice posts push_token and platform to /devices', () async {
    final api = _FakeApiService()..setFakeToken(true);
    final auth = AuthService(api);

    await auth.registerDevice(pushToken: 'fcm-123', platform: 'android');

    expect(api.posts, hasLength(1));
    expect(api.posts.first['path'], '/devices');
    expect(api.posts.first['body'], {
      'push_token': 'fcm-123',
      'platform': 'android',
    });
  });

  test('PushNotificationService.initialize and syncToken do not throw without Firebase config', () async {
    final api = _FakeApiService()..setFakeToken(true);
    final auth = AuthService(api);
    final push = PushNotificationService(auth, api);
    final repo = AuthRepository(auth, api, PreferencesService(), push);

    await push.initialize();
    await repo.syncPushToken();
    await push.clearToken();

    expect(push.consumeInitialMessage(), isNull);
  });
}
