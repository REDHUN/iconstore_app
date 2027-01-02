import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/cart/cart_screen.dart';
import 'package:icon_customer/screens/cart/widgets/cart_exchange.dart';
import 'package:icon_customer/screens/cart/widgets/cart_line.dart';
import 'package:icon_customer/screens/cart/widgets/cart_totals.dart';
import 'package:icon_customer/screens/cart/widgets/qty_stepper.dart';
import 'package:icon_customer/screens/checkout/checkout_screen.dart';
import 'package:icon_customer/screens/login/login_screen.dart';
import 'package:icon_customer/screens/product_details/widgets/product_exchange_card.dart';
import 'package:icon_customer/screens/sell_start/sell_start_screen.dart';
import 'package:icon_customer/screens/shell/widgets/sky_sheet_page.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/amount_bar.dart';
import 'package:icon_customer/ui/components/app_buttons.dart';
import 'package:icon_customer/ui/components/app_pressable.dart';

import '../../support/cart.dart';
import '../../support/components.dart';

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is AppPressable && w.semanticLabel == label,
);

Finder _inBar(String words) =>
    find.descendant(of: find.byType(AmountBar), matching: find.text(words));

Finder _inList(String words) =>
    find.descendant(of: find.byType(CartTotals), matching: find.text(words));

bool _works(WidgetTester tester, String label) =>
    tester.widget<AppPressable>(_button(label)).onTap != null;

/// Until a phone is out and its message has come in. Not until all is still: the
/// line for "Undo" moves for as long as the message is there.
Future<void> _removed(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

List<String> _names(WidgetTester tester) => [
  for (final line in tester.widgetList<CartLine>(find.byType(CartLine)))
    cartName(line.item.name).name,
];

/// The words that do not fit where they stand.
List<String> _cut(WidgetTester tester) => [
  for (final p in tester.renderObjectList<RenderParagraph>(
    find.byType(RichText, skipOffstage: false),
  ))
    if (p.didExceedMaxLines) p.text.toPlainText(),
];

const _galaxy = 'Samsung Galaxy S24 Ultra 5G';

void main() {
  setUpAll(loadAppFonts);

  group('the name', () {
    test('ends where the last brackets start', () {
      expect(cartName('Apple iPhone 14 (Black, 128 GB)'), (
        name: 'Apple iPhone 14',
        kind: 'Black, 128 GB',
      ));
      expect(cartName('Apple iPhone SE (2nd gen) (Red, 64 GB)'), (
        name: 'Apple iPhone SE (2nd gen)',
        kind: 'Red, 64 GB',
      ));
    });

    test('stays whole without brackets at the end', () {
      for (final name in [
        'Apple iPhone 14',
        'Apple iPhone SE (2022) 64 GB',
        'Apple iPhone 14 ()',
        '(Black, 128 GB)',
        'Apple iPhone 14 (Black',
        '',
      ]) {
        expect(cartName(name), (name: name, kind: null), reason: name);
      }
    });

    testWidgets('and the kind are two lines, and the cart keeps one text', (
      tester,
    ) async {
      final cart = await pumpCart(tester, items: [iphone14(), iphone15()]);
      expect(find.text('Apple iPhone 14'), findsOneWidget);
      expect(find.text('Black, 128 GB'), findsOneWidget);
      expect(find.text('Apple iPhone 15 Pro'), findsOneWidget);
      expect(cart.items.first.name, 'Apple iPhone 14 (Black, 128 GB)');
    });
  });

  group('a phone', () {
    testWidgets('alone shows its price once', (tester) async {
      await pumpCart(tester, items: [iphone14()]);
      expect(find.text('1 item'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CartLine),
          matching: find.text('₹39,900'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('each'), findsNothing);
      expect(_inBar('Total'), findsOneWidget);
      expect(_inBar('₹39,900'), findsOneWidget);
    });

    testWidgets('twice shows both together, and what one costs', (
      tester,
    ) async {
      final cart = await pumpCart(tester, items: [iphone14()]);
      await tester.tap(_button('More'));
      await tester.pump();
      expect(cart.items.single.qty, 2);
      expect(find.text('2 items'), findsOneWidget);
      expect(find.text('₹39,900 each'), findsOneWidget);
      expect(find.text('₹79,800'), findsNWidgets(2));

      await tester.tap(_button('Fewer'));
      await tester.pump();
      expect(find.text('1 item'), findsOneWidget);
      expect(find.textContaining('each'), findsNothing);
    });

    testWidgets('cannot be fewer than one', (tester) async {
      final cart = await pumpCart(tester, items: [iphone14()]);
      expect(_works(tester, 'Fewer'), isFalse);
      expect(_works(tester, 'More'), isTrue);
      await tester.tap(_button('Fewer'));
      await tester.pump();
      expect(cart.items.single.qty, 1);
    });

    testWidgets('cannot be more than ten', (tester) async {
      final cart = await pumpCart(tester, items: [iphone14(9)]);
      await tester.tap(_button('More'));
      await tester.pump();
      expect(cart.items.single.qty, 10);
      expect(_works(tester, 'More'), isFalse);
      expect(_works(tester, 'Fewer'), isTrue);
      await tester.tap(_button('More'));
      await tester.pump();
      expect(cart.items.single.qty, 10);
    });

    testWidgets('is read out in one go, and then its buttons', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCart(tester, items: [iphone14(2)]);
      final read = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal(
          startNode: find.semantics.byLabel(RegExp('^Apple iPhone 14')),
          endNode: find.semantics.byLabel('Remove'),
        ))
          node.label,
      ];
      expect(read, [
        'Apple iPhone 14, Black, 128 GB, ₹79,800, ₹39,900 each',
        'Fewer',
        '2',
        'More',
        'Remove',
      ]);
      semantics.dispose();
    });

    testWidgets('has buttons that are easy to hit', (tester) async {
      await pumpCart(tester, items: [iphone14()]);
      expect(tester.getSize(find.byType(QtyStepper)).height, 44);
      expect(tester.getSize(_button('Fewer')), const Size(44, 44));
      expect(tester.getSize(_button('More')), const Size(44, 44));
      expect(tester.getSize(_button('Remove')), const Size(48, 48));
    });

    testWidgets('is the only part that a new quantity draws again', (
      tester,
    ) async {
      await pumpCart(tester, items: [iphone14(), iphone15()]);
      final drawn = <Type>[];
      debugOnRebuildDirtyWidget = (e, _) => drawn.add(e.widget.runtimeType);
      await tester.tap(_button('More').first);
      await tester.pump();
      debugOnRebuildDirtyWidget = null;
      expect(drawn.where((t) => t == CartLine), hasLength(1));
      expect(drawn, isNot(contains(SkySheetPage)));
      expect(drawn, isNot(contains(CartExchange)));
    });
  });

  group('removing', () {
    testWidgets('and Undo put the phone back in its place', (tester) async {
      final cart = await pumpCart(
        tester,
        items: [iphone15(), iphone14(3), galaxy()],
        size: const Size(412, 1400),
      );
      await tester.tap(_button('Remove').at(1));
      await _removed(tester);
      expect(_names(tester), [
        'Apple iPhone 15 Pro',
        'Samsung Galaxy S24 Ultra 5G',
      ]);
      expect(
        find.text('Apple iPhone 14 (Black, 128 GB) removed'),
        findsOneWidget,
      );
      // Over the bar, not on it.
      expect(
        tester.getBottomLeft(find.byType(SnackBar)).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(AmountBar)).dy),
      );

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(_names(tester), [
        'Apple iPhone 15 Pro',
        'Apple iPhone 14',
        'Samsung Galaxy S24 Ultra 5G',
      ]);
      expect(cart.items[1].qty, 3);
    });

    testWidgets('the last phone leaves an empty cart, and Undo works there', (
      tester,
    ) async {
      final cart = await pumpCart(tester, items: [iphone14()]);
      await tester.tap(_button('Remove'));
      await _removed(tester);
      expect(find.text('Your cart is empty'), findsOneWidget);
      expect(find.byType(AmountBar), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(cart.items.single.productId, 1);
      expect(_inBar('₹39,900'), findsOneWidget);
    });

    testWidgets('can be undone for 5 seconds, and then no more', (
      tester,
    ) async {
      final cart = await pumpCart(tester, items: [iphone14(), iphone15()]);
      await tester.tap(_button('Remove').first);
      await _removed(tester);
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(cart.items, hasLength(2));
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(_button('Remove').first);
      await _removed(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
      expect(cart.items.single.productId, 2);
    });

    testWidgets('a second phone takes the place of the first message', (
      tester,
    ) async {
      final cart = await pumpCart(tester, items: [iphone14(), iphone15()]);
      await tester.tap(_button('Remove').first);
      await _removed(tester);
      await tester.tap(_button('Remove').first);
      await _removed(tester);
      expect(find.text('Apple iPhone 15 Pro removed'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(cart.items.single.productId, 2);
    });
  });

  group('the exchange', () {
    testWidgets('is the offer of the product page while there is none', (
      tester,
    ) async {
      await pumpCart(tester, items: [iphone14()]);
      final card = find.byType(ProductExchangeCard);
      expect(tester.getSize(card).height, 150);
      expect(find.text('Order total'), findsNothing);
      expect(find.text('Items total'), findsNothing);
      expect(
        find.text('Taxes and delivery are calculated on the order.'),
        findsOneWidget,
      );
      await tester.tap(card);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.widget<SellStartScreen>(find.byType(SellStartScreen)),
        isA<SellStartScreen>().having((s) => s.exchangeMode, 'mode', isTrue),
      );
    });

    testWidgets('names the old phone, and the list says what it takes off', (
      tester,
    ) async {
      final cart = await pumpCart(
        tester,
        items: [iphone14(2)],
        exchange: iphone11(13790),
      );
      expect(find.byType(ProductExchangeCard), findsNothing);
      expect(find.text('Apple iPhone 11, 128 GB'), findsOneWidget);
      expect(find.text('Up to ₹13,790 credit applied'), findsOneWidget);
      expect(_inList('₹79,800'), findsOneWidget);
      expect(_inList('−₹13,790'), findsOneWidget);
      expect(_inList('₹66,010'), findsOneWidget);
      expect(_inBar('Net total'), findsOneWidget);
      expect(_inBar('₹66,010'), findsOneWidget);

      await tester.tap(_button('Remove exchange'));
      await tester.pumpAndSettle();
      expect(cart.exchange, isNull);
      expect(find.byType(ProductExchangeCard), findsOneWidget);
      expect(find.text('Order total'), findsNothing);
      expect(_inBar('Total'), findsOneWidget);
      expect(_inBar('₹79,800'), findsOneWidget);
    });

    testWidgets('can be changed', (tester) async {
      await pumpCart(tester, items: [iphone14()], exchange: iphone11(13790));
      await tester.tap(_button('Change exchange'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SellStartScreen), findsOneWidget);
    });

    testWidgets('never takes off more than the phones cost', (tester) async {
      await pumpCart(tester, items: [iphone14()], exchange: iphone11(50000));
      expect(_inList('₹39,900'), findsOneWidget);
      expect(_inList('−₹39,900'), findsOneWidget);
      expect(_inList('₹0'), findsOneWidget);
      expect(_inBar('Net total'), findsOneWidget);
      expect(_inBar('₹0'), findsOneWidget);
    });
  });

  group('empty', () {
    testWidgets('it has the bag and one way on', (tester) async {
      await pumpCart(tester);
      expect(find.text('Your cart'), findsOneWidget);
      expect(find.textContaining(RegExp(r'\bitems?\b')), findsNothing);
      expect(find.text('Your cart is empty'), findsOneWidget);
      expect(
        find.text(
          'Browse certified refurbished phones and add one to your cart.',
        ),
        findsOneWidget,
      );
      expect(find.byType(CartExchange), findsNothing);
      expect(find.byType(AmountBar), findsNothing);
      expect(find.textContaining('Taxes'), findsNothing);
      expect(tester.getSize(find.byType(PrimaryButton)).height, 56);

      await tester.tap(find.text('Browse phones'));
      await tester.pumpAndSettle();
      expect(find.byType(CartScreen), findsNothing);
      expect(find.text('First page'), findsOneWidget);
    });
  });

  group('the bar', () {
    testWidgets('asks for the login before the checkout', (tester) async {
      await pumpCart(tester, items: [iphone14()]);
      await tester.tap(_inBar('Checkout'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(CheckoutScreen), findsNothing);
    });

    testWidgets('has its button beside the amount, and reads the amount out', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpCart(tester, items: [iphone14()]);
      expect(
        tester.getSize(
          find.descendant(
            of: find.byType(AmountBar),
            matching: find.byType(PrimaryButton),
          ),
        ),
        const Size(208, 56),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Total, ₹39,900')),
        matchesSemantics(label: 'Total, ₹39,900', isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('has its button under the amount with large words', (
      tester,
    ) async {
      await pumpCart(tester, items: [iphone14()], text: 2);
      expect(
        tester.getTopLeft(_inBar('Checkout')).dy,
        greaterThan(tester.getBottomLeft(_inBar('₹39,900')).dy),
      );
    });
  });

  group('nothing is cut off', () {
    for (final (name, size, text) in const [
      ('on a small phone', Size(360, 640), 1.0),
      ('on a very narrow phone', Size(320, 640), 1.0),
      ('on a large phone', Size(480, 1040), 1.0),
      ('on its side', Size(915, 412), 1.0),
      ('with larger words', Size(360, 640), 1.3),
      ('with words twice as large', Size(360, 640), 2.0),
      ('with words twice as large on its side', Size(915, 412), 2.0),
    ]) {
      testWidgets(name, (tester) async {
        await pumpCart(
          tester,
          items: [iphone14(2), iphone15(), galaxy(10)],
          exchange: iphone11(113790),
          size: size,
          text: text,
        );
        expectNoOverflow(tester);
        final list = find.byType(ListView);
        // At the usual size a name has two lines at most, and on a phone this
        // narrow that is too little for the longest.
        final long = size.width < 360 ? _galaxy : null;
        for (var i = 0; i < 12; i++) {
          expect(_cut(tester).where((words) => words != long), isEmpty);
          await tester.drag(list, const Offset(0, -260));
          await tester.pumpAndSettle();
          expectNoOverflow(tester);
        }
        expect(
          find.text('Taxes and delivery are calculated on the order.'),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox());
        await pumpCart(tester, size: size, text: text);
        expectNoOverflow(tester);
        expect(_cut(tester), isEmpty);
        await tester.ensureVisible(find.text('Browse phones'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Browse phones'));
        await tester.pumpAndSettle();
        expect(find.byType(CartScreen), findsNothing);
      });
    }
  });

  testWidgets('the page follows the theme of the shop', (tester) async {
    final theme = AppThemeColors.of(
      main: const Color(0xFFF5C518),
      accent: const Color(0xFFE8540F),
      page: const Color(0xFFFFFDF5),
      text: const Color(0xFF1A1A1A),
    );
    await pumpCart(
      tester,
      items: [iphone14()],
      exchange: iphone11(13790),
      theme: theme,
    );
    expectNoOverflow(tester);
    final button = tester.widget<PrimaryButton>(
      find.descendant(
        of: find.byType(AmountBar),
        matching: find.byType(PrimaryButton),
      ),
    );
    expect(button.color, MarketColors.of(theme!).fill);
    expect(button.color, isNot(MarketColors.of(AppThemeColors.own).fill));
  });
}
