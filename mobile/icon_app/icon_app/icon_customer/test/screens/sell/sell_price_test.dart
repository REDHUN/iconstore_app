import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/cart/cart_screen.dart';
import 'package:icon_customer/screens/product_details/widgets/product_exchange_card.dart';
import 'package:icon_customer/screens/sell_booking/sell_booking_screen.dart';
import 'package:icon_customer/screens/sell_quote/quote_breakdown.dart';
import 'package:icon_customer/screens/sell_quote/sell_quote_screen.dart';
import 'package:icon_customer/screens/sell_quote/widgets/sell_quote_summary_card.dart';
import 'package:icon_customer/screens/sell_start/sell_start_screen.dart';

import '../../support/cart.dart' show iphone14;
import '../../support/components.dart';
import '../../support/sell.dart';

const _quote = {
  'max_price': 37540,
  'price': 15390,
  'deductions': [
    {'label': 'No', 'amount': 13139},
    {'label': 'Yes, valid bill available', 'amount': -1877},
    {'label': 'Minor scratches', 'amount': 10888},
  ],
};

SellQuoteScreen _price({
  String name = 'Apple iPhone 15',
  Map<String, dynamic> quote = _quote,
  bool exchange = false,
}) => SellQuoteScreen(
  model: {'id': 3, 'display_name': name, 'image': null},
  variant: const {'id': 31, 'name': '128 GB'},
  quote: quote,
  optionIds: const [10],
  exchangeMode: exchange,
  reasons: const [
    QuoteReason(
      label: 'No',
      subject: '1',
      reason: 'Can you make calls \u2014 No',
    ),
  ],
);

/// "−₹13,139" as a number.
int _amount(String words) =>
    int.parse(words.replaceAll(RegExp(r'[^0-9]'), '')) *
    (words.startsWith('\u2212') ? -1 : 1);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('"How we got here" adds up to the price', (tester) async {
    await pumpSell(tester, _price());
    final shown = [
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(SellQuoteDeductionsCard),
          matching: find.textContaining('\u20b9'),
        ),
      ))
        text.data!,
    ];
    expect(shown.first, '\u20b937,540');
    expect(shown.last, '\u20b915,390');
    expect(shown, contains('+\u20b91,877'));
    expect(
      shown.sublist(0, shown.length - 1).map(_amount).reduce((a, b) => a + b),
      15390,
    );
    expect(find.text('Max price for 128 GB'), findsOneWidget);
    expect(find.text('Can you make calls \u2014 No'), findsOneWidget);
  });

  testWidgets('the reasons are open at the start, and can be put away', (
    tester,
  ) async {
    await pumpSell(tester, _price());
    expect(find.text('You get'), findsOneWidget);
    await tester.tap(find.text('Hide'));
    await settleSell(tester);
    expect(find.text('You get'), findsNothing);
    await tester.tap(find.text('Show'));
    await settleSell(tester);
    expect(find.text('You get'), findsOneWidget);
  });

  testWidgets('says what still has to happen, and leads back to the answers', (
    tester,
  ) async {
    await pumpSell(tester, _price(), opened: true);
    expect(
      find.text('The final price is confirmed after a quick check at pickup.'),
      findsOneWidget,
    );
    expect(
      find.text('Remove your iCloud or Google account before pickup.'),
      findsOneWidget,
    );
    final again = find.bySemanticsLabel('Recheck my answers');
    expect(tester.getSize(again).height, greaterThanOrEqualTo(48));
    await tester.tap(again);
    await settleSell(tester);
    expect(find.text('First page'), findsOneWidget);
  });

  testWidgets('selling goes on to the booking', (tester) async {
    await pumpSell(tester, _price());
    await tester.tap(find.bySemanticsLabel('Sell for \u20b915,390'));
    await settleSell(tester);
    expect(find.byType(SellBookingScreen), findsOneWidget);
    expect(find.text('Confirm & sell for \u20b915,390'), findsOneWidget);
  });

  testWidgets('an exchange goes from the cart through every page and back', (
    tester,
  ) async {
    final sell = FakeSell()..quote = {..._quote, 'price': 15390};
    final cart = await pumpSell(
      tester,
      const CartScreen(),
      sell: sell,
      opened: true,
      items: [iphone14()],
    );
    await tester.ensureVisible(find.byType(ProductExchangeCard));
    await tester.tap(find.byType(ProductExchangeCard));
    await settleSell(tester);
    expect(find.text('Exchange your phone'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Apple'));
    await settleSell(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^iPhone 15, ')));
    await settleSell(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Continue')));
    await settleSell(tester);
    for (final answer in ['Yes', 'Older']) {
      await tester.tap(find.text(answer));
      await settleSell(tester);
    }
    await tester.tap(find.bySemanticsLabel(RegExp('^Get')));
    await settleSell(tester);

    // What the phone in the cart costs with it.
    expect(find.byType(ExchangeEffectRow), findsOneWidget);
    expect(find.text('\u20b924,510'), findsOneWidget);
    expect(sell.sent, isEmpty);
    await tester.tap(
      find.bySemanticsLabel('Apply \u20b915,390 exchange credit'),
    );
    await settleSell(tester);
    expect(find.byType(CartScreen), findsOneWidget);
    expect(find.byType(SellStartScreen), findsNothing);
    expect(cart.exchangeCredit, 15390);
    expect(cart.exchange!.variantId, 31);
    expect(cart.exchange!.deviceName, 'Apple iPhone 15 (128 GB)');
    expect(cart.exchange!.optionIds, sell.priced.single.$2);
  });

  testWidgets('selling says nothing about a phone in the cart', (tester) async {
    await pumpSell(tester, _price(), items: [iphone14()]);
    expect(find.byType(ExchangeEffectRow), findsNothing);
  });

  testWidgets('nothing is cut on small, large and turned phones', (
    tester,
  ) async {
    for (final (size, text) in [
      (const Size(320, 640), 1.0),
      (const Size(360, 640), 2.0),
      (const Size(480, 1040), 1.3),
      (const Size(915, 412), 1.0),
    ]) {
      await pumpSell(
        tester,
        _price(
          name: 'Samsung Galaxy Z Fold6 Ultra Special Edition Enterprise',
          exchange: true,
        ),
        size: size,
        text: text,
        items: [iphone14()],
      );
      expectNoOverflow(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await settleSell(tester);
      expectNoOverflow(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
