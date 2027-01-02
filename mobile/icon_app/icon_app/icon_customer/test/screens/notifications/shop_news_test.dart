import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/shop_news.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/main.dart';
import 'package:icon_customer/repositories/account_repository.dart';
import 'package:icon_customer/repositories/market_repository.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/chat_thread/chat_thread_screen.dart';
import 'package:icon_customer/screens/listing_details/listing_details_screen.dart';
import 'package:icon_customer/screens/notifications/notifications_screen.dart';
import 'package:icon_customer/screens/order_detail/order_detail_screen.dart';
import 'package:icon_customer/screens/product_details/product_details_screen.dart';
import 'package:icon_customer/screens/repair_detail/repair_detail_screen.dart';
import 'package:icon_customer/screens/sell_request_detail/sell_request_detail_screen.dart';
import 'package:icon_customer/services/push_notification_service.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/app_feedback.dart';
import 'package:icon_customer/ui/components/app_glyph.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/chat.dart';
import '../../support/components.dart';
import '../../support/product_pages.dart';

/// News from the shop: what its message looks like, where "View" goes, and the
/// page it is about when that is open already.
void main() {
  setUpAll(loadAppFonts);

  late _Push push;
  late _Account account;
  late FakeChat chat;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setupDependencies();
    _put<PushNotificationService>(push = _Push());
    _put<AccountRepository>(account = _Account());
    _put<MarketRepository>(chat = FakeChat());
    _put<ShopRepository>(FakeShop(productDetail()));
  });

  Widget app(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthState(FakeAuth())),
      ChangeNotifierProvider(create: (_) => CartState()),
      ChangeNotifierProvider(create: (_) => MarketState(chat)),
    ],
    child: child,
  );

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// A tap on a notification of the phone.
  Future<void> tapOn(WidgetTester tester, String? model, int id) async {
    push.taps.add(_news(model, id));
    await wait(tester);
  }

  /// Opens the app on its list of notifications.
  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(const IconApp()));
    await tester.pump();
    await tapOn(tester, null, 0);
    expect(find.byType(NotificationsScreen), findsOneWidget);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  /// News that the phone did not show.
  Future<void> arrives(
    WidgetTester tester,
    String? model,
    int id, {
    String title = 'Order shipped',
    String body = 'It is on its way.',
  }) async {
    push.arrive(_news(model, id, title: title, body: body));
    await wait(tester);
  }

  final all = <String, (AppGlyph, Type, int Function(Widget))>{
    'sale.order': (AppGlyph.truck, OrderDetail, (w) => (w as OrderDetail).id),
    'icon.repair.booking': (
      AppGlyph.repair,
      RepairDetail,
      (w) => (w as RepairDetail).id,
    ),
    'icon.buyback.order': (
      AppGlyph.rupee,
      SellRequestDetail,
      (w) => (w as SellRequestDetail).id,
    ),
    'icon.marketplace.thread': (
      AppGlyph.message,
      ChatThreadScreen,
      (w) => (w as ChatThreadScreen).threadId!,
    ),
    'icon.marketplace.listing': (
      AppGlyph.tag,
      ListingScreen,
      (w) => (w as ListingScreen).listingId,
    ),
    'product.template': (
      AppGlyph.bell,
      ProductScreen,
      (w) => (w as ProductScreen).productId,
    ),
  };

  final icon = find.descendant(
    of: find.byType(SnackBar),
    matching: find.byType(AppIcon),
  );

  for (final MapEntry(key: model, value: (glyph, page, idOf)) in all.entries) {
    testWidgets('$model has its icon, and "View" opens its page', (
      tester,
    ) async {
      await open(tester);
      await arrives(tester, model, 7);
      expect(tester.widget<AppIcon>(icon.last).glyph, glyph);
      expect(find.text('Order shipped'), findsOneWidget);
      expect(find.text('It is on its way.'), findsOneWidget);
      await tester.tap(find.text('View'));
      await wait(tester);
      expect(idOf(tester.widget(find.byType(page))), 7);
      expect(find.text('View'), findsNothing);
      await close(tester);
    });

    testWidgets('a row about $model opens its page too', (tester) async {
      account.rows = [
        {
          'title': 'News',
          'body': 'Words',
          'res_model': model,
          'res_id': 7,
          'is_read': false,
        },
      ];
      await tester.pumpWidget(
        app(
          MaterialApp(
            theme: buildAppTheme(),
            home: const NotificationsScreen(),
          ),
        ),
      );
      await wait(tester);
      await tester.tap(find.text('News'));
      await wait(tester);
      expect(idOf(tester.widget(find.byType(page))), 7);
      await close(tester);
    });
  }

  test('news without a page of its own has the bell and no page', () {
    for (final data in [
      <String, dynamic>{},
      {'res_model': 'res.partner', 'res_id': '3'},
      {'res_model': 'sale.order', 'res_id': false},
    ]) {
      expect(newsPage(newsSubject(data)), isNull);
    }
    expect(newsGlyph((model: 'res.partner', id: 3)), AppGlyph.bell);
  });

  for (final (model, page, name) in [
    ('sale.order', OrderDetail, 'order'),
    ('icon.repair.booking', RepairDetail, 'repair'),
    ('icon.buyback.order', SellRequestDetail, 'sell'),
  ]) {
    testWidgets('news about the $name that is open loads it again', (
      tester,
    ) async {
      await open(tester);
      await tapOn(tester, model, 5);
      expect(find.byType(page), findsOneWidget);
      expect(account.asked, ['$name 5']);
      expect(find.text('NAME-1'), findsWidgets);

      // While it is on its way the page has what it had.
      account.wait = Completer();
      account.number = 2;
      await arrives(tester, model, 5);
      expect(account.asked, ['$name 5', '$name 5']);
      expect(find.text('NAME-1'), findsWidgets);
      expect(find.text('Order shipped'), findsOneWidget);
      expect(find.text('View'), findsNothing);
      account.wait!.complete();
      await wait(tester);
      expect(find.text('NAME-2'), findsWidgets);

      await tester.tap(find.text('Order shipped'));
      await wait(tester);
      expect(find.byType(page, skipOffstage: false), findsOneWidget);
      expect(find.text('Order shipped'), findsOneWidget);

      // A failure changes nothing.
      account.fails = true;
      push.arrivals.add(_news(model, 5));
      await wait(tester);
      expect(account.asked, hasLength(3));
      expect(find.text('NAME-2'), findsWidgets);
      await close(tester);
    });
  }

  testWidgets('also when the phone showed it, and a tap opens no second page', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, 'sale.order', 5);
    account.number = 2;
    push.arrivals.add(_news('sale.order', 5));
    await wait(tester);
    expect(find.text('NAME-2'), findsWidgets);
    expect(find.byType(SnackBar), findsNothing);

    account.number = 3;
    await tapOn(tester, 'sale.order', 5);
    expect(find.text('NAME-3'), findsWidgets);
    expect(find.byType(OrderDetail, skipOffstage: false), findsOneWidget);
    await close(tester);
  });

  testWidgets('news about another order has "View", and opens that one', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, 'sale.order', 5);
    await arrives(tester, 'sale.order', 6);
    expect(account.asked, ['order 5']);
    await tester.tap(find.text('View'));
    await wait(tester);
    expect(tester.widget<OrderDetail>(find.byType(OrderDetail)).id, 6);
    await close(tester);
  });

  testWidgets('a page under another one loads again and stays there', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, 'sale.order', 5);
    await tapOn(tester, 'icon.repair.booking', 8);
    account.asked.clear();
    await arrives(tester, 'sale.order', 5);
    expect(account.asked, ['order 5']);
    expect(find.byType(RepairDetail), findsOneWidget);
    expect(find.byType(OrderDetail), findsNothing);
    expect(find.text('View'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a sheet over the page does not hide that it is open', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, 'sale.order', 5);
    unawaited(
      showAppSheet<void>(
        context: tester.element(find.byType(OrderDetail)),
        builder: (_) => const Text('A sheet'),
      ),
    );
    await wait(tester);
    await arrives(tester, 'sale.order', 5);
    expect(find.text('Order shipped'), findsOneWidget);
    expect(find.text('View'), findsNothing);
    await tapOn(tester, 'sale.order', 5);
    expect(find.byType(OrderDetail, skipOffstage: false), findsOneWidget);
    await close(tester);
  });

  testWidgets('a chat that is open shows the words and no message', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, 'icon.marketplace.thread', 1);
    chat.messages = [...chat.messages, said(3, 'Can I come today?')];
    final before = chat.asked.length;
    push.arrive(_news('icon.marketplace.thread', 1));
    await tester.pump();
    expect(chat.asked, hasLength(before + 1));
    await wait(tester);
    expect(find.text('Can I come today?'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tapOn(tester, 'icon.marketplace.thread', 1);
    expect(find.byType(ChatThreadScreen, skipOffstage: false), findsOneWidget);
    await arrives(tester, 'icon.marketplace.thread', 2);
    expect(find.text('View'), findsOneWidget);
    await close(tester);
  });

  testWidgets('news that waited for "Undo" looks again where it is', (
    tester,
  ) async {
    await open(tester);
    showAppMessage(
      ScaffoldMessenger.of(tester.element(find.byType(NotificationsScreen))),
      kind: MessageKind.removed,
      text: 'A phone removed',
      onUndo: () {},
    );
    await wait(tester);
    await arrives(tester, 'sale.order', 5);
    expect(find.text('A phone removed'), findsOneWidget);
    expect(find.text('Order shipped'), findsNothing);
    await tapOn(tester, 'sale.order', 5);
    await tester.pump(const Duration(seconds: 4));
    await wait(tester);
    expect(find.text('A phone removed'), findsNothing);
    expect(find.text('Order shipped'), findsOneWidget);
    expect(find.text('View'), findsNothing);
    await close(tester);
  });
}

RemoteMessage _news(
  String? model,
  int id, {
  String title = 'Order shipped',
  String body = 'It is on its way.',
}) => RemoteMessage(
  notification: RemoteNotification(title: title, body: body),
  data: model == null ? const {} : {'res_model': model, 'res_id': '$id'},
);

void _put<T extends Object>(T fake) {
  if (sl.isRegistered<T>()) sl.unregister<T>();
  sl.registerSingleton<T>(fake);
}

class _Account implements AccountRepository {
  List<Map<String, dynamic>> rows = const [];
  final asked = <String>[];

  /// In the name of what it answers, to tell one answer from the next.
  int number = 1;
  bool fails = false;
  Completer<void>? wait;

  Future<Map<String, dynamic>> _answer(String what) async {
    asked.add(what);
    await wait?.future;
    if (fails) throw Exception('no internet');
    return {'id': 5, 'name': 'NAME-$number', 'state': 'sale', 'lines': []};
  }

  @override
  Future<Map<String, dynamic>> fetchNotifications() async => {'items': rows};
  @override
  Future<Map<String, dynamic>> fetchOrder(int id) => _answer('order $id');
  @override
  Future<Map<String, dynamic>> fetchRepairBooking(int id) =>
      _answer('repair $id');
  @override
  Future<Map<String, dynamic>> fetchSellRequest(int id) => _answer('sell $id');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Push implements PushNotificationService {
  final taps = StreamController<RemoteMessage>.broadcast();
  final arrivals = StreamController<RemoteMessage>.broadcast();
  final _foreground = StreamController<RemoteMessage>.broadcast();

  /// A message that the phone did not show.
  void arrive(RemoteMessage message) {
    arrivals.add(message);
    _foreground.add(message);
  }

  @override
  Stream<RemoteMessage> get onNotificationTap => taps.stream;
  @override
  Stream<RemoteMessage> get onMessageArrived => arrivals.stream;
  @override
  Stream<RemoteMessage> get onForegroundMessage => _foreground.stream;
  @override
  RemoteMessage? consumeInitialMessage() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
