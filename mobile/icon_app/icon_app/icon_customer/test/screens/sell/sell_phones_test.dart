import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/sell_start/sell_start_screen.dart';
import 'package:icon_customer/core/format.dart';
import 'package:icon_customer/screens/sell_start/widgets/sell_phone_card.dart';

import '../../support/components.dart';
import '../../support/sell.dart';

/// Steps 1 and 2: the brand and the phone.
void main() {
  setUpAll(loadAppFonts);

  TextEditingController search(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!;

  Future<void> openBrand(WidgetTester tester, String brand) async {
    await tester.tap(find.bySemanticsLabel(brand));
    await settleSell(tester);
  }

  test('the brand is left out only at the start of a name', () {
    expect(withoutBrand('Apple iPhone 16e', 'Apple'), 'iPhone 16e');
    expect(withoutBrand('APPLE iPhone 16e', 'Apple'), 'iPhone 16e');
    expect(withoutBrand('Nothing Phone 3a', 'Nothing'), 'Phone 3a');
    // Not a part of a word, not the whole name, and not without a brand.
    expect(withoutBrand('OnePlus 13', 'One'), 'OnePlus 13');
    expect(withoutBrand('Apple', 'Apple'), 'Apple');
    expect(withoutBrand('Apple iPhone 16e', null), 'Apple iPhone 16e');
    expect(withoutBrand('Apple iPhone 16e', ''), 'Apple iPhone 16e');
  });

  testWidgets('Back is on the first page only when there is a page behind it', (
    tester,
  ) async {
    await pumpSell(tester, const SellStartScreen());
    expect(find.text('Sell your phone'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await pumpSell(tester, const SellStartScreen(), opened: true);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settleSell(tester);
    expect(find.text('First page'), findsOneWidget);
  });

  testWidgets('a phone without a price says nothing about one', (tester) async {
    await pumpSell(tester, const SellStartScreen());
    await openBrand(tester, 'Apple');
    expect(
      find.bySemanticsLabel('iPhone 15, get up to ₹67,000'),
      findsOneWidget,
    );
    // One the shop sent no price for, and one with a price of nought.
    expect(find.bySemanticsLabel('iPhone 14'), findsNWidgets(2));
    expect(find.bySemanticsLabel('iPhone 14 Plus'), findsOneWidget);
    expect(find.textContaining('₹0'), findsNothing);
    expect(find.textContaining('Get up to'), findsNWidgets(2));
  });

  testWidgets(
    'a series narrows the phones, and "All models" brings them back',
    (tester) async {
      await pumpSell(tester, const SellStartScreen());
      await openBrand(tester, 'Apple');
      await tester.tap(find.bySemanticsLabel('iPhone 14').first);
      await settleSell(tester);
      expect(find.byType(SellPhoneCard), findsNWidgets(2));
      await tester.tap(find.bySemanticsLabel('All models'));
      await settleSell(tester);
      expect(find.byType(SellPhoneCard), findsNWidgets(4));
    },
  );

  testWidgets('a search without a brand shows whole names, and emptying it '
      'leads back to the brands without closing the keyboard', (tester) async {
    final phones = FakePhones();
    await pumpSell(tester, const SellStartScreen(), phones: phones);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'iphone');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settleSell(tester);
    expect(phones.asked, [(null, 'iphone')]);
    expect(find.bySemanticsLabel('Step 2 of 4, Model'), findsOneWidget);
    expect(find.text('Sell your phone'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Apple iPhone 15, get up to ₹67,000'),
      findsOneWidget,
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '');
    await settleSell(tester);
    expect(find.text('Choose your brand'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('the cross empties the search, and keeps the brand', (
    tester,
  ) async {
    final phones = FakePhones();
    await pumpSell(tester, const SellStartScreen(), phones: phones);
    expect(find.bySemanticsLabel('Clear search'), findsNothing);
    await openBrand(tester, 'Samsung');
    await tester.enterText(find.byType(TextField), 'fold');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settleSell(tester);
    await tester.tap(find.bySemanticsLabel('Clear search'));
    await settleSell(tester);
    expect(phones.asked, [(2, ''), (2, 'fold'), (2, '')]);
    expect(search(tester).text, isEmpty);
    expect(find.text('Which Samsung phone?'), findsOneWidget);
  });

  testWidgets('phones stand two to a row, and one in large type', (
    tester,
  ) async {
    for (final (scale, each) in [(1.0, 2), (2.0, 1)]) {
      await pumpSell(tester, const SellStartScreen(), text: scale);
      await tester.ensureVisible(find.bySemanticsLabel('Apple'));
      await tester.pump();
      await openBrand(tester, 'Apple');
      final tops = {
        for (final card in find.byType(SellPhoneCard).evaluate())
          tester.getTopLeft(find.byWidget(card.widget)).dy,
      };
      expect(tops.length, 4 ~/ each);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('nothing is cut on small, large and turned phones', (
    tester,
  ) async {
    const long = 'Samsung Galaxy Z Fold6 Ultra Special Edition Enterprise';
    for (final (size, scale) in [
      (const Size(320, 640), 1.0),
      (const Size(360, 640), 2.0),
      (const Size(480, 1040), 1.0),
      (const Size(915, 412), 1.0),
    ]) {
      final phones = FakePhones()
        ..brands = ['Samsung', 'Nothing Technology']
        ..popular = [phone(1, long), phone(2, 'Apple iPhone 15')]
        ..models = [phone(1, long), phone(2, 'Samsung S24', upTo: 0)];
      await pumpSell(
        tester,
        const SellStartScreen(),
        phones: phones,
        size: size,
        text: scale,
        opened: true,
      );
      expectNoOverflow(tester);
      await tester.scrollUntilVisible(
        find.bySemanticsLabel('Samsung'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.bySemanticsLabel('Samsung'));
      await tester.pump();
      await openBrand(tester, 'Samsung');
      expect(find.text('Which Samsung phone?'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Galaxy Z Fold6 Ultra Special Edition Enterprise, '
          'get up to ₹67,000',
        ),
        findsOneWidget,
      );
      expectNoOverflow(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
