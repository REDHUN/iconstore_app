import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/main.dart';
import 'package:icon_customer/repositories/account_repository.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/notifications/notifications_screen.dart';
import 'package:icon_customer/screens/product_details/product_details_screen.dart';
import 'package:icon_customer/services/push_notification_service.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/components.dart';
import '../../support/product_pages.dart';

/// "Back in stock" names the phone, `product.template`, and opens it: from the
/// list in the app and from the message on the phone.
void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setupDependencies();
    _put<ShopRepository>(FakeShop(productDetail()));
  });

  Widget app(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthState(FakeAuth())),
      ChangeNotifierProvider(create: (_) => CartState()),
      ChangeNotifierProvider(create: (_) => MarketState()),
    ],
    child: child,
  );

  testWidgets('from the list of notifications', (tester) async {
    _put<AccountRepository>(_Account());
    await tester.pumpWidget(
      app(
        MaterialApp(theme: buildAppTheme(), home: const NotificationsScreen()),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Back in stock'));
    await settle(tester);
    expect(
      tester.widget<ProductScreen>(find.byType(ProductScreen)).productId,
      7,
    );
  });

  testWidgets('from the message on the phone', (tester) async {
    final push = _Push();
    _put<PushNotificationService>(push);
    await tester.pumpWidget(app(const IconApp()));
    await tester.pump();
    push.taps.add(
      const RemoteMessage(
        data: {'res_model': 'product.template', 'res_id': '7'},
      ),
    );
    await settle(tester);
    expect(
      tester.widget<ProductScreen>(find.byType(ProductScreen)).productId,
      7,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
}

void _put<T extends Object>(T fake) {
  if (sl.isRegistered<T>()) sl.unregister<T>();
  sl.registerSingleton<T>(fake);
}

class _Account implements AccountRepository {
  @override
  Future<Map<String, dynamic>> fetchNotifications() async => {
    'items': [
      {
        'title': 'Back in stock',
        'body': 'Apple iPhone 11 is available again.',
        'res_model': 'product.template',
        'res_id': 7,
        'is_read': false,
      },
    ],
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Push implements PushNotificationService {
  final taps = StreamController<RemoteMessage>.broadcast();

  @override
  Stream<RemoteMessage> get onNotificationTap => taps.stream;
  @override
  Stream<RemoteMessage> get onMessageArrived => const Stream.empty();
  @override
  Stream<RemoteMessage> get onForegroundMessage => const Stream.empty();
  @override
  RemoteMessage? consumeInitialMessage() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
