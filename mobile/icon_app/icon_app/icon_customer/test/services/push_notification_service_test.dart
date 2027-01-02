import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/services/api_service.dart';
import 'package:icon_customer/services/auth_service.dart';
import 'package:icon_customer/services/phone_notifications.dart';
import 'package:icon_customer/services/push_notification_service.dart';

const _shipped = RemoteMessage(
  messageId: 'm1',
  notification: RemoteNotification(
    title: 'Order shipped',
    body: 'Your order S00005 is on its way.',
  ),
  data: {'res_model': 'sale.order', 'res_id': '5'},
);

/// A message that comes while the app is open is a notification of the phone,
/// and the bar inside the app only when the phone does not show it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  late bool allowed;
  Map<String, Object?>? launch;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls = [];
    allowed = true;
    launch = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'initialize' => true,
        'areNotificationsEnabled' => allowed,
        'getNotificationAppLaunchDetails' => launch,
        _ => null,
      };
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  Iterable<MethodCall> shown() => calls.where((c) => c.method == 'show');

  Future<List<RemoteMessage>> inApp(PhoneNotifications phone) async {
    final api = ApiService();
    final push = PushNotificationService(AuthService(api), api, phone);
    final bar = <RemoteMessage>[];
    final arrived = <RemoteMessage>[];
    push.onForegroundMessage.listen(bar.add);
    push.onMessageArrived.listen(arrived.add);
    await push.showMessage(_shipped);
    await pumpEventQueue();
    expect(arrived, [_shipped], reason: 'whoever shows it');
    return bar;
  }

  test('the phone shows it, on the channel that slides in', () async {
    final phone = PhoneNotifications();
    await phone.initialize((_) {});
    expect(await inApp(phone), isEmpty);

    final args = shown().single.arguments as Map;
    expect(args['title'], 'Order shipped');
    expect(args['body'], 'Your order S00005 is on its way.');
    final details = args['platformSpecifics'] as Map;
    expect(details['channelId'], 'icon_updates');
    expect(details['importance'], Importance.high.value);
    final made = calls.singleWhere(
      (c) => c.method == 'createNotificationChannel',
    );
    expect((made.arguments as Map)['id'], 'icon_updates');
    expect((made.arguments as Map)['importance'], Importance.high.value);
  });

  test('the bar in the app when notifications are switched off', () async {
    allowed = false;
    final phone = PhoneNotifications();
    await phone.initialize((_) {});
    expect(await inApp(phone), [_shipped]);
    expect(shown(), isEmpty);
  });

  test('the bar in the app on an iPhone, which shows its own', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final phone = PhoneNotifications();
    await phone.initialize((_) {});
    expect(await inApp(phone), [_shipped]);
    expect(calls, isEmpty);
  });

  test('a tap brings back what the message is about', () async {
    final taps = <RemoteMessage>[];
    final phone = PhoneNotifications();
    await phone.initialize(taps.add);
    await phone.show(_shipped);
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        MethodCall('didReceiveNotificationResponse', {
          'notificationId': 1,
          'payload': (shown().single.arguments as Map)['payload'],
          'notificationResponseType': 0,
        }),
      ),
      (_) {},
    );
    expect(taps.single.data, _shipped.data);
  });

  test('a notification that started the app is not lost', () async {
    launch = {
      'notificationLaunchedApp': true,
      'notificationResponse': {
        'notificationId': 1,
        'payload': jsonEncode(_shipped.data),
        'notificationResponseType': 0,
      },
    };
    final first = await PhoneNotifications().initialize((_) {});
    expect(first?.data, _shipped.data);
  });
}
