import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/request_widgets.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/account_repository.dart';
import 'package:icon_customer/repositories/payment_repository.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/checkout/checkout_screen.dart';
import 'package:icon_customer/screens/notifications/notifications_screen.dart';
import 'package:icon_customer/screens/order_detail/order_detail_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/cart.dart';
import '../../support/components.dart';
import '../../support/product_pages.dart';

/// One order as the customer sees it: how far it is, what is still to be paid
/// and what comes back.
void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setupDependencies();
  });

  group('the steps', () {
    for (final (stage, done) in [
      ('confirmed', 1),
      ('packed', 2),
      ('out_for_delivery', 3),
      ('delivered', 4),
    ]) {
      testWidgets('$stage ticks $done of the four', (tester) async {
        await _open(tester, _order({'stage': stage}));
        final steps = find.byType(StatusTimeline);
        for (final name in [
          'Order confirmed',
          'Packed',
          'Out for delivery',
          'Delivered',
        ]) {
          expect(
            find.descendant(of: steps, matching: find.text(name)),
            findsOneWidget,
          );
        }
        expect(
          find.descendant(
            of: steps,
            matching: find.byIcon(Icons.check_circle_rounded),
          ),
          findsNWidgets(done),
        );
      });
    }

    for (final stage in [
      null,
      'awaiting_payment',
      'paid',
      'returned',
      'cancelled',
      'something_new',
    ]) {
      testWidgets('are not there for $stage', (tester) async {
        await _open(tester, _order({'stage': ?stage}));
        expect(find.byType(StatusTimeline), findsNothing);
        expect(find.text('Total'), findsOneWidget);
      });
    }
  });

  group('the courier', () {
    Map<String, dynamic> shipped(String? number) => _order({
      'stage': 'shipped',
      'state_label': 'Shipped',
      'steps': [
        for (final (key, label) in [
          ('confirmed', 'Order confirmed'),
          ('packed', 'Packed'),
          ('shipped', 'Shipped'),
          ('out_for_delivery', 'Out for delivery'),
          ('delivered', 'Delivered'),
        ])
          {'key': key, 'label': label},
      ],
      'shipments': [
        {'courier': 'BlueDart', 'tracking_number': number},
      ],
    });

    testWidgets('has the phone, and the number can be copied', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add('${(call.arguments as Map)['text']}');
          }
          return null;
        },
      );
      await _open(tester, shipped('BD 1001'));
      expect(
        find.descendant(
          of: find.byType(StatusTimeline),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsNWidgets(3),
      );
      expect(find.text('BlueDart'), findsOneWidget);
      await _press(tester, 'BD 1001');
      expect(copied, ['BD 1001']);
      expect(find.text('Tracking number copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('is named without a number too', (tester) async {
      await _open(tester, shipped(null));
      expect(find.text('BlueDart'), findsOneWidget);
      expect(find.text('Tracking no.'), findsNothing);
    });

    testWidgets('is not there when our own staff bring it', (tester) async {
      await _open(tester, _order({'stage': 'packed', 'shipments': const []}));
      expect(find.text('Courier'), findsNothing);
      expect(find.text('Shipped'), findsNothing);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      await _open(
        tester,
        shipped('BD 1001 2002 3003 4004 5005 6006'),
        size: const Size(320, 2600),
        text: 2,
      );
      expectNoOverflow(tester);
    });
  });

  group('the payment', () {
    testWidgets('can still be made for an order the shop has confirmed', (
      tester,
    ) async {
      final payments = _Payments(_order({'stage': 'confirmed'}));
      _put<PaymentRepository>(payments);
      await _open(
        tester,
        _order({
          'stage': 'confirmed',
          'can_pay': true,
          'payment_status': 'pending',
        }),
      );
      expect(find.text('Pending'), findsOneWidget);
      expect(find.textContaining('Your phone is kept for you'), findsOneWidget);
      await _press(tester, 'Pay now (UPI / card)');
      expect(payments.paid, [630]);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Pay now (UPI / card)'), findsNothing);
      expect(find.textContaining('Your phone is kept for you'), findsNothing);
    });

    testWidgets('is asked for as before by a shop without the new words', (
      tester,
    ) async {
      await _open(
        tester,
        _order({
          'state': 'awaiting_payment',
          'awaiting_payment': true,
          'payment_status': 'pending',
        }),
      );
      expect(find.textContaining('only after the payment'), findsOneWidget);
      expect(find.text('Pay now (UPI / card)'), findsOneWidget);
    });

    for (final (due, shown) in [(250, true), (1000, false), (0, false)]) {
      testWidgets('of $due out of 1000 is ${shown ? '' : 'not '}named', (
        tester,
      ) async {
        await _open(
          tester,
          _order({
            'stage': 'confirmed',
            'can_pay': due > 0,
            'payment_status': due > 0 ? 'pending' : 'paid',
            'amount_total': 1000,
            'amount_due': due,
          }),
        );
        expect(find.text('Left to pay'), shown ? findsOneWidget : findsNothing);
      });
    }

    testWidgets('is not asked for when it is made', (tester) async {
      await _open(tester, _order({'stage': 'packed', 'can_pay': false}));
      expect(find.text('Pay now (UPI / card)'), findsNothing);
      expect(find.byType(RequestBanner), findsNothing);
    });
  });

  testWidgets('a cancelled order says that the payment comes back', (
    tester,
  ) async {
    await _open(
      tester,
      _order({
        'state': 'cancel',
        'state_label': 'Cancelled',
        'stage': 'cancelled',
        'refund_due': 34650,
      }),
    );
    expect(
      find.text(
        'S00634 was cancelled. Your payment of ₹34,650 will be refunded.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the old phone explains the total', (tester) async {
    await _open(
      tester,
      _order({
        'exchange_credit': 5250,
        'amount_total': 34650,
        'exchange': {'device': 'Apple iPhone 11, 64 GB'},
      }),
    );
    expect(find.text('Exchange (Apple iPhone 11, 64 GB)'), findsOneWidget);
    expect(find.text('-₹5,250'), findsOneWidget);
    expect(find.text('₹34,650'), findsOneWidget);
  });

  testWidgets('without an old phone there is no row for it', (tester) async {
    await _open(tester, _order({'exchange_credit': 0, 'exchange': null}));
    expect(find.textContaining('Exchange'), findsNothing);
  });

  testWidgets('a message about an order opens it', (tester) async {
    _put<AccountRepository>(_Account(_order({'stage': 'packed'})));
    await _pump(tester, const NotificationsScreen());
    await tester.tap(find.text('Order packed'));
    await settle(tester);
    expect(tester.widget<OrderDetail>(find.byType(OrderDetail)).id, 630);
  });

  testWidgets('a new order is named by its number, not by its id', (
    tester,
  ) async {
    _put<ShopRepository>(_Shop());
    final cart = CartState()..add(iphone14());
    await _pump(tester, const CheckoutScreen(), cart: cart);
    for (final field in find.byType(TextFormField).evaluate().toList()) {
      await tester.enterText(find.byWidget(field.widget), '560001');
    }
    await _press(tester, 'Cash on delivery');
    await _press(tester, 'Place order');
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('S00634'), findsOneWidget);
    expect(find.text('#630'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  for (final (width, text) in [(360.0, 1.0), (360.0, 1.3), (320.0, 2.0)]) {
    testWidgets('everything fits at $width wide and text $text', (
      tester,
    ) async {
      await _open(
        tester,
        _order({
          'stage': 'out_for_delivery',
          'can_pay': true,
          'payment_status': 'pending',
          'state_label': 'Out for delivery',
          'exchange_credit': 5250,
          'exchange': {'device': 'Samsung Galaxy S24 Ultra 5G, 512 GB'},
        }),
        size: Size(width, 2400),
        text: text,
      );
      expectNoOverflow(tester);
    });
  }
}

/// As `/shop/orders/<id>` sends it, with [more] over it.
Map<String, dynamic> _order(Map<String, dynamic> more) => {
  'id': 630,
  'name': 'S00634',
  'state': 'sale',
  'state_label': 'Confirmed',
  'awaiting_payment': false,
  'payment_status': 'paid',
  'amount_untaxed': 39900,
  'amount_tax': 0,
  'amount_total': 39900,
  'item_count': 1,
  'lines': [
    {'name': 'Apple iPhone 14 (Black, 128 GB)', 'qty': 1.0, 'subtotal': 39900},
  ],
  'delivery_address': {'street': '1 Test Road', 'city': 'Kochi'},
  ...more,
};

Future<void> _open(
  WidgetTester tester,
  Map<String, dynamic> order, {
  Size size = const Size(412, 1400),
  double text = 1,
}) async {
  _put<AccountRepository>(_Account(order));
  await _pump(tester, const OrderDetail(id: 630), size: size, text: text);
}

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  CartState? cart,
  Size size = const Size(412, 1400),
  double text = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState(FakeAuth())),
        ChangeNotifierProvider.value(value: cart ?? CartState()),
      ],
      child: MaterialApp(theme: buildAppTheme(), home: page),
    ),
  );
  await settle(tester);
}

Future<void> _press(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
  await settle(tester);
}

void _put<T extends Object>(T fake) {
  if (sl.isRegistered<T>()) sl.unregister<T>();
  sl.registerSingleton<T>(fake);
}

class _Account implements AccountRepository {
  final Map<String, dynamic> order;
  _Account(this.order);

  @override
  Future<Map<String, dynamic>> fetchOrder(int id) async => order;

  @override
  Future<Map<String, dynamic>> fetchNotifications() async => {
    'items': [
      {
        'title': 'Order packed',
        'body': 'Your order S00634 is packed and leaves the shop soon.',
        'date': '2026-12-27 10:00:00',
        'read': false,
        'res_model': 'sale.order',
        'res_id': 630,
      },
    ],
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Payments implements PaymentRepository {
  final Map<String, dynamic> after;
  final paid = <int>[];
  _Payments(this.after);

  @override
  Future<OrderPaymentResult> payForOrder(int orderId) async {
    paid.add(orderId);
    return OrderPaymentPaid(after, paymentId: 'pay_1');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Shop implements ShopRepository {
  @override
  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> body) async =>
      _order({'payment_status': 'cod'});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
