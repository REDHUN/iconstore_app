import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/shop/widgets/home_heading.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

/// [left] from now, as the server writes a date.
String _in(Duration left) => DateTime.now()
    .toUtc()
    .add(left)
    .toIso8601String()
    .substring(0, 19)
    .replaceFirst('T', ' ');

Map<String, dynamic> _sale({
  Duration left = const Duration(days: 6, hours: 16, minutes: 38, seconds: 30),
  List<Map<String, dynamic>>? products,
  Map<String, dynamic> campaign = const {},
  Map<String, dynamic> section = const {},
}) => {
  'id': 7,
  'type': 'countdown_sale',
  'title': 'Flash Sale',
  'subtitle': 'Grab top deals before the timer ends',
  'action': {'type': 'collection', 'target_id': 2},
  'campaign': {
    'id': 1,
    'name': 'iCON Mega Phone Drop',
    'discount_label': 'Save on Certified Devices',
    'date_end': _in(left),
    ...campaign,
  },
  'products':
      products ??
      [
        productPayload(id: 1, name: 'Apple iPhone 11', inStock: false),
        productPayload(
          id: 2,
          name: 'Xiaomi Redmi Note 13 Pro 5G (New)',
          price: 15999,
          newPrice: 25999,
          savingPct: 38,
          variantCount: 12,
          colors: sampleColours,
        ),
      ],
  ...section,
};

Finder _on(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(ProductCard));

void main() {
  setUpAll(loadAppFonts);

  for (final (width, scale) in [
    (360.0, 1.0),
    (360.0, 1.6),
    (412.0, 1.0),
    (412.0, 1.6),
  ]) {
    testWidgets('nothing overflows at $width, text $scale', (tester) async {
      await pumpSection(
        tester,
        _sale(
          products: [
            productPayload(
              id: 1,
              name: 'Samsung Galaxy Z Fold6 Ultra Special Edition Enterprise',
              price: 129999,
              newPrice: 159900,
              colors: sampleColours,
            ),
            productPayload(id: 2, name: 'Pixel', image: null, savingPct: 0),
            productPayload(id: 3, name: 'Apple iPhone 11', inStock: false),
          ],
        ),
        width: width,
        textScale: scale,
      );
      expectNoOverflow(tester);
      // Never cut, whatever the size.
      expect(find.text('₹1,29,999'), findsOneWidget);
      expect(find.text('₹1,59,900'), findsOneWidget);
    });
  }

  testWidgets('it says what the sale is, and leads to all of it', (
    tester,
  ) async {
    final opened = await pumpSection(tester, _sale());
    expect(find.text('Flash Sale'), findsOneWidget);
    expect(find.text('Save on Certified Devices'), findsOneWidget);
    await tester.tap(find.byType(HeadingLink));
    expect(opened.single.type, 'collection');
  });

  testWidgets('without a campaign line, the section says it in its own words', (
    tester,
  ) async {
    await pumpSection(tester, _sale(campaign: {'discount_label': null}));
    expect(find.text('Grab top deals before the timer ends'), findsOneWidget);
  });

  testWidgets('the clock counts in days, hours, minutes and seconds', (
    tester,
  ) async {
    await pumpSection(tester, _sale());
    expect(find.text('Ends in'), findsOneWidget);
    for (final part in ['6', 'days', '16', 'hours', '38', 'min', 'sec']) {
      expect(find.text(part), findsOneWidget, reason: part);
    }
    expect(
      find.bySemanticsLabel('Ends in 6 days, 16 hours, 38 minutes'),
      findsOneWidget,
    );
  });

  testWidgets('on the last day there are no days to count', (tester) async {
    await pumpSection(
      tester,
      _sale(left: const Duration(hours: 1, minutes: 7, seconds: 30)),
    );
    expect(find.text('days'), findsNothing);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('hour'), findsOneWidget);
    expect(find.text('07'), findsOneWidget);
  });

  testWidgets('a sale that is over is not shown', (tester) async {
    await pumpSection(tester, _sale(left: const Duration(seconds: -5)));
    expect(find.text('Flash Sale'), findsNothing);
    expect(find.byType(ProductCard), findsNothing);
  });

  testWidgets('a sale with no end shows no clock', (tester) async {
    await pumpSection(tester, _sale(campaign: {'date_end': null}));
    expect(find.text('Ends in'), findsNothing);
    expect(find.byType(ProductCard), findsNWidgets(2));
  });

  testWidgets('a phone that is sold out comes last and offers no price', (
    tester,
  ) async {
    await pumpSection(tester, _sale());
    final buyable = _on('Xiaomi Redmi Note 13 Pro 5G');
    final gone = _on('Apple iPhone 11');
    expect(tester.getTopLeft(buyable).dx, lessThan(tester.getTopLeft(gone).dx));
    Finder within(Finder card, Finder what) =>
        find.descendant(of: card, matching: what);

    expect(within(buyable, find.text('From')), findsOneWidget);
    expect(within(buyable, find.text('₹15,999')), findsOneWidget);
    expect(within(buyable, find.text('38% off')), findsOneWidget);
    expect(within(buyable, find.byType(ColourSwatchRow)), findsOneWidget);

    expect(within(gone, find.text('Sold out')), findsOneWidget);
    expect(within(gone, find.text('Notify me')), findsOneWidget);
    expect(within(gone, find.byType(PriceBlock)), findsNothing);
  });

  testWidgets('two cards side by side are the size in the drawing', (
    tester,
  ) async {
    await pumpSection(tester, _sale());
    final cards = find.byType(ProductCard);
    expect(tester.getSize(cards.first), tester.getSize(cards.last));
    expect(tester.getSize(cards.first).width, 164);
  });

  testWidgets('"Ends in" can be read on the navy', (tester) async {
    await pumpSection(tester, _sale());
    final ink = tester.widget<Text>(find.text('Ends in')).style!.color!;
    const ground = AppPalette.midnightNavyTangerineLight;
    final ratio =
        (ink.computeLuminance() + 0.05) /
        (ground.surfaceInverse.computeLuminance() + 0.05);
    expect(ratio, greaterThan(4.5));
  });
}
