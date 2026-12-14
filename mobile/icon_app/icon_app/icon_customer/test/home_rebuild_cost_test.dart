import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'support/mock_network.dart';
import 'package:icon_customer/common/widgets/animations/animated_favourite_button.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/shop/shop_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A home payload with enough sections and cards to make a whole-page rebuild
/// cost something measurable.
Map<String, dynamic> _payload({int sections = 4}) {
  Map<String, dynamic> product(int id) => {
    'id': id,
    'name': 'Apple iPhone 1$id',
    'image': 'https://cdn.example/$id.png',
    'price': 42999 + id,
    'new_price': 79900,
    'saving_pct': 46,
    'phone_type': 'refurbished',
    'phone_type_label': 'iCON Renewed',
    'storage': '128 GB',
    'in_stock': true,
    'brand': 'Apple',
  };

  Map<String, dynamic> carousel(int id, String title) => {
    'id': id,
    'type': 'product_carousel',
    'sequence': id,
    'title': title,
    'config': {'show_header': true, 'limit': 8},
    'products': [for (var i = 0; i < 8; i++) product(id * 100 + i)],
  };

  return {
    'layout_version': 1,
    'sections': [for (var i = 1; i <= sections; i++) carousel(i, 'Section $i')],
  };
}

MockAdapter _clientWith(int sections) => MockAdapter((r) async {
  final path = r.uri.path.replaceFirst('/api/v1', '');
  if (path == '/home') {
    return ResponseBody.fromString(
      jsonEncode({'ok': true, 'data': _payload(sections: sections)}),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
  return ResponseBody.fromString(
    jsonEncode({'ok': true, 'data': {}}),
    200,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
});

/// Builds the store home and returns how many widgets Flutter rebuilt when the
/// first wishlist heart was tapped.
///
/// `debugPrintRebuildDirtyWidgets` names every widget the framework rebuilds in
/// a frame, so counting its lines over one tap is a direct measurement of what
/// that tap costs — not a proxy for it.
Future<int> _rebuildsOnWishlistTap(
  WidgetTester tester, {
  int sections = 4,
}) async {
  var count = 0;
  final previousPrint = debugPrint;

  await runWithClient(() async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthState()),
          ChangeNotifierProvider(create: (_) => CartState()),
          ChangeNotifierProvider(create: (_) => MarketState()),
        ],
        child: MaterialApp(theme: buildTheme(), home: const ShopScreen()),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }

    final heart = find.byType(AnimatedFavouriteButton).first;
    expect(heart, findsOneWidget);

    debugPrintRebuildDirtyWidgets = true;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null && message.trim().isNotEmpty) count++;
    };
    await tester.tap(heart);
    await tester.pump();
    debugPrintRebuildDirtyWidgets = false;
    debugPrint = previousPrint;
  }, () => _clientWith(sections));

  return count;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    debugPrintRebuildDirtyWidgets = false;
  });

  testWidgets('favouriting a phone rebuilds one card, not the page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    // The cost of a tap must not depend on how long the page is. The home page
    // used to sit inside one Consumer<ShopViewModel>, so a tap on a heart
    // marked the whole CustomScrollView dirty — measured at 1,782 widgets for
    // a four-section page, and it would have been more for a longer one.
    final onShortPage = await _rebuildsOnWishlistTap(tester, sections: 1);
    final onLongPage = await _rebuildsOnWishlistTap(tester, sections: 6);

    expect(onShortPage, greaterThan(0), reason: 'the heart never filled in');
    expect(
      onLongPage,
      onShortPage,
      reason:
          'a tap cost $onShortPage widgets on a one-section page and '
          '$onLongPage on a six-section one, so the page is still being '
          'rebuilt around the heart',
    );
  });

  testWidgets('a tap costs about one card', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final rebuilt = await _rebuildsOnWishlistTap(tester);

    // One product card is a card surface, an ink response, an image panel, a
    // stack of badges and six pieces of type: a couple of hundred elements. The
    // ceiling is loose on purpose — it is here to catch a page-wide rebuild
    // returning, not to pin an exact number that any unrelated edit would
    // break.
    expect(
      rebuilt,
      lessThan(400),
      reason: 'a wishlist tap rebuilt $rebuilt widgets',
    );
  });
}
