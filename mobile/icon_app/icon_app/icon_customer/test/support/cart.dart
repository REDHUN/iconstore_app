import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/screens/cart/cart_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import 'login.dart' show FakeLogin;
import 'market.dart' show marketPhoto;

CartItem iphone14([int qty = 1]) => CartItem(
  productId: 1,
  name: 'Apple iPhone 14 (Black, 128 GB)',
  price: 39900,
  image: 'https://example.test/14.webp',
  qty: qty,
);

/// A phone with neither a kind nor a photo.
CartItem iphone15([int qty = 1]) =>
    CartItem(productId: 2, name: 'Apple iPhone 15 Pro', price: 99900, qty: qty);

/// The longest a name, a kind and a price get.
CartItem galaxy([int qty = 1]) => CartItem(
  productId: 3,
  name: 'Samsung Galaxy S24 Ultra 5G (Titanium Violet, 12 GB / 512 GB)',
  price: 128999,
  image: 'https://example.test/s24.webp',
  qty: qty,
);

ExchangeSelection iphone11(double price) => ExchangeSelection(
  variantId: 1,
  deviceName: 'Apple iPhone 11, 128 GB',
  optionIds: const [],
  quotedPrice: price,
);

/// The cart over a first page, for a customer who is not logged in.
Future<CartState> pumpCart(
  WidgetTester tester, {
  List<CartItem> items = const [],
  ExchangeSelection? exchange,
  Size size = const Size(412, 915),
  double text = 1,
  AppColors? theme,
}) async {
  setupDependencies();
  ListingPicture.picture = (_) => MemoryImage(marketPhoto);
  addTearDown(ListingPicture.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final cart = CartState();
  items.forEach(cart.add);
  if (exchange != null) cart.setExchange(exchange);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState(FakeLogin())),
        ChangeNotifierProvider.value(value: cart),
      ],
      child: MaterialApp(
        theme: theme == null ? buildAppTheme() : buildAppTheme(theme),
        home: const Scaffold(body: Text('First page')),
      ),
    ),
  );
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(MaterialPageRoute<void>(builder: (_) => const CartScreen()));
  await tester.pumpAndSettle();
  return cart;
}
