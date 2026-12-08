import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/account/account_screen.dart';
import 'package:icon_customer/screens/cart/cart_screen.dart';
import 'package:icon_customer/screens/checkout/checkout_screen.dart';
import 'package:icon_customer/screens/order_detail/order_detail_screen.dart';
import 'package:icon_customer/screens/orders/orders_screen.dart';
import 'package:icon_customer/screens/profile/profile_screen.dart';
import 'package:icon_customer/screens/repair_detail/repair_detail_screen.dart';
import 'package:icon_customer/screens/sell_request_detail/sell_request_detail_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Layout cover for the five screens of the buying flow that had none.
///
/// Cart, checkout, account, profile and orders were the screens carrying their
/// own spacing and colours, and the ones moved onto the design system's screen
/// gutter and type scale. They are also the screens where a long product name,
/// a five-figure total and a scaled-up text size meet in a narrow row, so they
/// are rendered at the extremes rather than only at one comfortable size.

const _sizes = {
  'small phone': Size(320, 640),
  'phone': Size(390, 844),
  'large phone': Size(430, 932),
  'tablet': Size(834, 1112),
};

/// A bag with a deliberately long product name and a five-figure line total.
void _fill(CartState cart) {
  cart.add(
    CartItem(
      productId: 1,
      name: 'iPhone 12 Pro Max 256GB Pacific Blue (Refurbished, Grade A)',
      image: null,
      price: 48999,
    ),
  );
  cart.add(CartItem(productId: 2, name: 'Redmi 9', image: null, price: 6499));
  cart.add(CartItem(productId: 2, name: 'Redmi 9', image: null, price: 6499));
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
  bool withCart = false,
  bool signedIn = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final cart = CartState();
  if (withCart) _fill(cart);
  final auth = AuthState();
  if (signedIn) {
    auth.user = {'id': 7, 'name': 'Test Buyer', 'email': 'buyer@example.com'};
  }

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthState>.value(value: auth),
        ChangeNotifierProvider<CartState>.value(value: cart),
        ChangeNotifierProvider(create: (_) => MarketState()),
      ],
      child: MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
            padding: const EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: child,
        ),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  final client = MockClient(
    (r) async => http.Response(
      jsonEncode({'ok': true, 'data': const []}),
      200,
      headers: {'content-type': 'application/json'},
    ),
  );

  group('the buying flow holds its layout', () {
    for (final entry in _sizes.entries) {
      testWidgets('a full cart on a ${entry.key}', (tester) async {
        await _pump(
          tester,
          const CartScreen(),
          size: entry.value,
          withCart: true,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a full cart on a small phone at 1.6x text', (tester) async {
      await _pump(
        tester,
        const CartScreen(),
        size: _sizes['small phone']!,
        textScale: 1.6,
        withCart: true,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty cart hides the total bar', (tester) async {
      await _pump(tester, const CartScreen());
      // The bar used to be a null `bottomNavigationBar`; it is now a
      // Selector that shrinks away, which must leave nothing behind.
      expect(find.byType(TotalBar), findsNothing);
      expect(find.text('Checkout'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a full cart shows its total and a checkout action', (
      tester,
    ) async {
      await _pump(tester, const CartScreen(), withCart: true);
      expect(find.byType(TotalBar), findsOneWidget);
      expect(find.text('Checkout'), findsOneWidget);
      // 48,999 + 2 x 6,499
      expect(find.textContaining('61,997'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('checkout on a small phone at 1.6x text', (tester) async {
      await _pump(
        tester,
        const CheckoutScreen(),
        size: _sizes['small phone']!,
        textScale: 1.6,
        withCart: true,
        signedIn: true,
      );
      expect(find.text('Place order'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the profile form is grouped', (tester) async {
      await _pump(tester, const ProfileScreen(), signedIn: true);
      // The form used to be one undifferentiated column of fields.
      expect(find.text('Your details'), findsOneWidget);
      expect(find.text('Delivery address'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final key in ['small phone', 'tablet']) {
      testWidgets('account on a $key', (tester) async {
        await _pump(
          tester,
          const AccountScreen(),
          size: _sizes[key]!,
          signedIn: true,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('orders on a $key', (tester) async {
        await http.runWithClient(
          () => _pump(
            tester,
            const OrdersScreen(),
            size: _sizes[key]!,
            signedIn: true,
          ),
          () => client,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('orders shows the large title, not a Material AppBar', (
      tester,
    ) async {
      await http.runWithClient(
        () => _pump(tester, const OrdersScreen(), signedIn: true),
        () => client,
      );
      expect(find.byType(PageHeader), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('My orders'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the record detail screens match the lists they open from', () {
    // The record lists moved to the large title; these three are what a tap on
    // a row opens, so they are where a leftover AppBar would be most jarring.
    final screens = <String, Widget>{
      'order detail': const OrderDetail(id: 1),
      'repair detail': const RepairDetail(id: 1),
      'sell request detail': const SellRequestDetail(id: 1),
    };

    for (final entry in screens.entries) {
      testWidgets('${entry.key} shows the large title', (tester) async {
        await http.runWithClient(
          () => _pump(tester, entry.value, signedIn: true),
          () => client,
        );
        expect(find.byType(PageHeader), findsOneWidget);
        expect(find.byType(AppBar), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('${entry.key} holds up on a small phone at 1.6x', (
        tester,
      ) async {
        await http.runWithClient(
          () => _pump(
            tester,
            entry.value,
            size: _sizes['small phone']!,
            textScale: 1.6,
            signedIn: true,
          ),
          () => client,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
