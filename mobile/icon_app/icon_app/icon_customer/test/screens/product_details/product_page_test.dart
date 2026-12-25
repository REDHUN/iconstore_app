import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/screens/cart/cart_screen.dart';
import 'package:icon_customer/screens/login/login_screen.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/product_pages.dart';

void main() {
  setUpAll(loadAppFonts);

  const cutout = ValueKey('cutout');
  const card = ValueKey('photo card');

  StickyActionBar bar(WidgetTester tester) =>
      tester.widget(find.byType(StickyActionBar));

  Future<void> tapBar(WidgetTester tester) async {
    await tester.tap(find.text(bar(tester).actionLabel));
    await settle(tester);
  }

  group('photos', () {
    testWidgets('a cut-out floats on the navy', (tester) async {
      await pumpProductPage(tester, FakeShop(productDetail()));
      expect(find.byKey(cutout), findsOneWidget);
      expect(find.byKey(card), findsNothing);
      expectNoOverflow(tester);
    });

    testWidgets('any other photo is on a white card with round corners', (
      tester,
    ) async {
      // `null` is a server that sends no `gallery` at all.
      for (final kind in [false, null]) {
        await pumpProductPage(tester, FakeShop(productDetail(cutout: kind)));
        expect(find.byKey(cutout), findsNothing);
        final box =
            tester.widget<Container>(find.byKey(card)).decoration!
                as BoxDecoration;
        expect(box.color, AppPalette.midnightNavyTangerineLight.surface);
        expect(box.borderRadius, AppRadius.heroCardR);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('no photo is said, not left blank', (tester) async {
      await pumpProductPage(tester, FakeShop(productDetail(images: const [])));
      expect(find.text('Image coming soon'), findsOneWidget);
      expect(find.byKey(card), findsNothing);
      expectNoOverflow(tester);
    });

    testWidgets('swiping moves the counter, and one photo has none', (
      tester,
    ) async {
      final shots = [for (var i = 0; i < 3; i++) 'https://example.test/$i.png'];
      await pumpProductPage(tester, FakeShop(productDetail(images: shots)));
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 900);
      await settle(tester);
      expect(find.text('2 / 3'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      await pumpProductPage(tester, FakeShop(productDetail()));
      expect(find.textContaining(' / '), findsNothing);
    });

    for (final kind in [true, false]) {
      testWidgets('flies back to its card, ${kind ? 'cut out' : 'on white'}', (
        tester,
      ) async {
        const tile = Key('tile');
        await pumpProductPage(
          tester,
          FakeShop(productDetail(cutout: kind)),
          heroTag: 'phone',
          under: const Align(
            alignment: Alignment.bottomLeft,
            child: Hero(
              tag: 'phone',
              child: SizedBox(key: tile, width: 80, height: 80),
            ),
          ),
        );
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final mid = tester.getSize(find.byKey(tile));
        expect(mid.height, inExclusiveRange(80, AppProduct.photo.height));
        await settle(tester);
        expect(tester.getSize(find.byKey(tile)), const Size(80, 80));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('nothing below moves when the photos change', (tester) async {
      await pumpProductPage(
        tester,
        FakeShop(
          productDetail(
            inStock: {11, 12},
            variantImages: {12: 'https://example.test/white.png'},
          ),
        ),
      );
      expect(find.text('Shown in another colour'), findsOneWidget);
      final before = tester.getTopLeft(find.text('Storage'));
      await tester.tap(find.text('White'));
      await settle(tester);
      expect(find.text('Shown in another colour'), findsNothing);
      expect(tester.getTopLeft(find.text('Storage')), before);
    });
  });

  group('the button', () {
    testWidgets('adds to the bag, then goes to it', (tester) async {
      final cart = await pumpProductPage(tester, FakeShop(productDetail()));
      expect(bar(tester).actionLabel, 'Add to bag');
      await tapBar(tester);
      expect(cart.items.single.productId, 11);
      expect(bar(tester).actionLabel, 'Go to bag (1)');
      await tapBar(tester);
      expect(find.byType(CartScreen), findsOneWidget);
    });

    testWidgets('is "Sold out" and dead when the server cannot tell anybody', (
      tester,
    ) async {
      final shop = FakeShop(productDetail(inStock: {}))
        ..alertsError = noSuchPage();
      await pumpProductPage(tester, shop);
      expect(bar(tester).actionLabel, 'Sold out');
      expect(bar(tester).onAction, isNull);
      expect(find.textContaining('Notify me'), findsNothing);
    });

    testWidgets('asks, says so in green, and takes it back', (tester) async {
      final shop = FakeShop(productDetail(inStock: {}));
      await pumpProductPage(tester, shop);
      expect(bar(tester).actionLabel, 'Notify me');
      await tapBar(tester);
      expect(bar(tester).actionLabel, "We'll tell you");
      expect(bar(tester).done, isTrue);
      await tapBar(tester);
      expect(bar(tester).actionLabel, 'Notify me');
      expect(shop.calls, ['ask 11', 'cancel 11']);
    });

    testWidgets('remembers what was asked on another day', (tester) async {
      await pumpProductPage(
        tester,
        FakeShop(productDetail(inStock: {}))..waiting.add(11),
      );
      expect(bar(tester).actionLabel, "We'll tell you");
    });

    testWidgets('a guest signs in first, and then it goes on', (tester) async {
      final shop = FakeShop(productDetail(inStock: {}))
        ..alertsError = ApiException('Log in.', status: 401);
      final auth = FakeAuth(hasToken: false);
      await pumpProductPage(tester, shop, auth: auth);
      await tapBar(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
      auth.hasToken = true;
      shop.alertsError = null;
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await settle(tester);
      expect(shop.calls, ['ask 11']);
      expect(bar(tester).actionLabel, "We'll tell you");
    });

    testWidgets('a guest who does not sign in asks for nothing', (
      tester,
    ) async {
      final shop = FakeShop(productDetail(inStock: {}));
      await pumpProductPage(tester, shop, auth: FakeAuth(hasToken: false));
      await tapBar(tester);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await settle(tester);
      expect(shop.calls, isEmpty);
      expect(bar(tester).actionLabel, 'Notify me');
    });

    testWidgets('a failure is told and can be tried again', (tester) async {
      final shop = FakeShop(productDetail(inStock: {}))
        ..askError = ApiException('Cannot reach the server.', code: 'network');
      await pumpProductPage(tester, shop);
      await tapBar(tester);
      expect(find.text('Cannot reach the server.'), findsOneWidget);
      expect(bar(tester).actionLabel, 'Notify me');
      expect(bar(tester).onAction, isNotNull);
      expect(bar(tester).busy, isFalse);
    });
  });

  group('options', () {
    testWidgets('a sold-out one moves to a phone that can be bought', (
      tester,
    ) async {
      await pumpProductPage(tester, FakeShop(productDetail(inStock: {11, 14})));
      expect(find.text('64 GB, Black'), findsOneWidget);
      await tester.tap(find.text('128 GB'));
      await settle(tester);
      expect(find.text('128 GB, White'), findsOneWidget);
      expect(bar(tester).actionLabel, 'Add to bag');
    });

    testWidgets('a grade has its guide, and any other attribute is drawn', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpProductPage(
        tester,
        FakeShop(
          productDetail(
            attributes: [
              {
                'id': 3,
                'name': 'Condition',
                'values': [
                  {'id': 301, 'name': 'Good', 'price_extra': 0},
                  {'id': 302, 'name': 'Excellent', 'price_extra': 1500},
                  {'id': 303, 'name': 'Fair', 'price_extra': 0},
                ],
              },
              {
                'id': 4,
                'name': 'Charger in the box',
                'values': [
                  {'id': 401, 'name': 'Yes', 'price_extra': 900},
                ],
              },
            ],
          ),
        ),
      );
      for (final words in ['Condition', 'Excellent', 'Charger in the box']) {
        expect(find.text(words), findsOneWidget);
      }
      expect(find.text('Grade guide'), findsOneWidget);
      await tester.tap(find.text('Grade guide'));
      await settle(tester);
      expect(find.text('Excellent'), findsWidgets);
      handle.dispose();
    });

    testWidgets('a screen reader hears what is chosen and what is sold out', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpProductPage(tester, FakeShop(productDetail()));
      expect(
        tester.getSemantics(find.bySemanticsLabel('64 GB, Base price')),
        isSemantics(isSelected: true, isButton: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('White, sold out')),
        isSemantics(isSelected: false, isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });

  testWidgets('the exchange card names the phone attached, and lets it go', (
    tester,
  ) async {
    final cart = await pumpProductPage(tester, FakeShop(productDetail()));
    expect(find.text('Exchange your old phone'), findsOneWidget);
    final before = tester.getTopLeft(find.text('12-month warranty'));
    cart.setExchange(
      const ExchangeSelection(
        variantId: 1,
        deviceName: 'Galaxy S21',
        optionIds: [],
        quotedPrice: 14500,
      ),
    );
    await settle(tester);
    expect(find.text('Exchange: Galaxy S21'), findsOneWidget);
    expect(find.text('Up to ₹14,500 credit applied'), findsOneWidget);
    expect(tester.getTopLeft(find.text('12-month warranty')), before);
    await tester.tap(find.text('Remove'));
    await settle(tester);
    expect(cart.exchange, isNull);
  });

  testWidgets('all specifications open in place, in full', (tester) async {
    await pumpProductPage(
      tester,
      FakeShop(
        productDetail(
          specs: {
            'os': 'iOS 13',
            'rear_camera': '12 MP + 12 MP',
            'network': null,
          },
        ),
      ),
    );
    expect(find.text('12 + 12'), findsOneWidget);
    expect(find.text('iOS 13'), findsNothing);
    await tester.tap(find.text('All specifications'));
    await settle(tester);
    expect(find.text('iOS 13'), findsOneWidget);
    expect(find.text('12 MP + 12 MP'), findsOneWidget);
    expect(find.text('Network'), findsNothing);
  });

  group('more phones to look at', () {
    testWidgets('shows what each sells for, not what it cost when new', (
      tester,
    ) async {
      await pumpProductPage(
        tester,
        FakeShop(
          productDetail(),
          others: [productPayload(id: 8, price: 62999, newPrice: 79900)],
        ),
      );
      expect(find.text('More phones to look at'), findsOneWidget);
      expect(find.text('₹62,999'), findsOneWidget);
      expect(find.text('₹79,900'), findsNothing);
    });

    testWidgets('is not there when it is empty or fails', (tester) async {
      for (final others in [<Map<String, dynamic>>[], null]) {
        await pumpProductPage(
          tester,
          FakeShop(productDetail(), others: others),
        );
        expect(find.text('More phones to look at'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  testWidgets('holds long names, large type and a narrow phone', (
    tester,
  ) async {
    for (final width in [360.0, 412.0]) {
      for (final scale in [1.0, 1.6]) {
        final shop = FakeShop(
          productDetail(
            name: 'Samsung Galaxy Z Fold6 Ultra Special Edition Enterprise',
            inStock: {},
            specs: {
              'display': '7.6" QHD+ Dynamic AMOLED 2X, 120Hz',
              'processor': 'Qualcomm Snapdragon 8 Gen 3 for Galaxy',
              'rear_camera': '200 MP + 50 MP + 12 MP + 10 MP',
              'battery': '4400 mAh',
            },
          ),
          others: [productPayload(id: 8)],
        );
        final values = (shop.product['attributes'] as List);
        values[0]['values'][0]['name'] = 'Refurbished 1 TB + 16 GB';
        values[1]['values'][0]['name'] = 'Natural Titanium';
        await pumpProductPage(
          tester,
          shop,
          width: width,
          height: 4200,
          textScale: scale,
          reducedMotion: true,
        );
        await tester.tap(find.text('All specifications'));
        await settle(tester);
        expectNoOverflow(tester);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('a saved heart can be seen on the navy', (tester) async {
    await pumpProductPage(tester, FakeShop(productDetail()));
    await tester.tap(find.bySemanticsLabel('Save to wishlist'));
    await settle(tester);
    final red = tester.widget<Icon>(find.byIcon(Icons.favorite_rounded)).color!;
    final light = red.computeLuminance() + 0.05;
    final navy = AppPalette.midnightNavyTangerineLight.headerGround;
    // 3 to 1 is what a glyph needs.
    expect(light / (navy.computeLuminance() + 0.05), greaterThan(3));
  });

  testWidgets('a phone that will not load can be tried again', (tester) async {
    await pumpProductPage(tester, _Offline(), height: 900);
    expect(find.byType(StickyActionBar), findsNothing);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(find.text('Share'), findsNothing);
    expectNoOverflow(tester);
  });
}

class _Offline extends FakeShop {
  _Offline() : super(const {});

  @override
  Future<Map<String, dynamic>> fetchProductDetail(int productId) async =>
      throw ApiException('Cannot reach the iCON server.', code: 'network');
}
