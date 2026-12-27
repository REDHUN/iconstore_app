import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/common/widgets/marketplace_widgets.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:provider/provider.dart';

import '../../support/components.dart';
import '../../support/market.dart';

void main() {
  setUpAll(loadAppFonts);
  setUp(() => ListingPicture.picture = (_) => MemoryImage(marketPhoto));
  tearDown(ListingPicture.reset);

  Future<void> pump(
    WidgetTester tester,
    Map<String, dynamic> listing, {
    double width = 180,
    double textScale = 1,
    VoidCallback? onTap,
  }) => pumpComponent(
    tester,
    ChangeNotifierProvider(
      create: (_) => MarketState(FakeMarket(const [])),
      child: Builder(
        builder: (context) => SizedBox(
          width: width,
          height: ListingCard.extentFor(context, width: width),
          child: ListingCard(listing: listing, onTap: onTap),
        ),
      ),
    ),
    height: 1200,
    textScale: textScale,
  );

  testWidgets('says which papers are there, and nothing when there are none', (
    tester,
  ) async {
    await pump(tester, ad(1, {'has_bill': true, 'has_box': true}));
    expect(find.text('Bill + Box'), findsOneWidget);
    await pump(tester, ad(1, {'has_bill': true}));
    expect(find.text('With bill'), findsOneWidget);
    await pump(tester, ad(1, {'has_box': true}));
    expect(find.text('With box'), findsOneWidget);
    await pump(tester, ad(1));
    expect(find.textContaining('box'), findsNothing);
    expect(find.textContaining('bill'), findsNothing);
  });

  testWidgets('has the storage only when the name does not', (tester) async {
    await pump(tester, ad(1, {'title': 'iPhone 13', 'storage': '128 GB'}));
    expect(find.text('128 GB'), findsOneWidget);
    await pump(
      tester,
      ad(1, {'title': 'iPhone 13, 128GB, Midnight', 'storage': '128 GB'}),
    );
    expect(find.text('128 GB'), findsNothing);
  });

  test('8 GB is not in 128 GB', () {
    expect(
      marketplaceSpec({'title': 'Galaxy S23 128 GB', 'storage': '8 GB'}),
      '8 GB',
    );
  });

  testWidgets('a sold phone says so in place of its condition', (tester) async {
    await pump(tester, ad(1, {'state': 'sold'}));
    expect(find.text('Sold'), findsOneWidget);
    expect(find.text('Good'), findsNothing);
  });

  testWidgets('an inspected phone has its badge and not the photo count', (
    tester,
  ) async {
    await pump(tester, ad(1, {'image_count': 4}));
    expect(find.text('4'), findsOneWidget);
    await pump(tester, ad(1, {'image_count': 4, 'is_inspected': true}));
    expect(find.text('iCON inspected'), findsOneWidget);
    expect(find.text('4'), findsNothing);
  });

  testWidgets('is read once, as one thing, and opens with a tap', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var opened = 0;
    await pump(
      tester,
      ad(1, {'title': 'iPhone 13', 'price': 28000, 'has_bill': true}),
      onTap: () => opened++,
    );
    final card = find.bySemanticsLabel(
      'iPhone 13, ₹28,000, Good, With bill, Alappuzha',
    );
    expect(card, findsOneWidget);
    expect(find.bySemanticsLabel('Save phone'), findsOneWidget);
    await tester.tap(card);
    expect(opened, 1);
    semantics.dispose();
  });

  testWidgets('each card is read before its own heart', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(
      tester,
      ChangeNotifierProvider(
        create: (_) => MarketState(FakeMarket(const [])),
        child: Builder(
          builder: (context) => Row(
            children: [
              for (final id in [1, 2])
                SizedBox(
                  width: 170,
                  height: ListingCard.extentFor(context, width: 170),
                  child: ListingCard(listing: ad(id), onTap: () {}),
                ),
            ],
          ),
        ),
      ),
    );
    expect(
      tester.semantics
          .simulatedAccessibilityTraversal()
          .map((node) => node.label.split(',').first)
          .where((label) => label.isNotEmpty),
      ['Phone 1', 'Save phone', 'Phone 2', 'Save phone'],
    );
    semantics.dispose();
  });

  for (final scale in [1.0, 1.6, 2.0]) {
    testWidgets('holds long words and a high price at text $scale', (
      tester,
    ) async {
      await pump(
        tester,
        ad(1, {
          'title': 'Samsung Galaxy S24 Ultra 5G Titanium Black Special Edition',
          'price': 1234567,
          'city': 'Thiruvananthapuram Medical College Junction',
          'distance_km': 118.4,
          'published_at': '2026-01-02 03:04:05',
          'has_bill': true,
          'has_box': true,
          'storage': '512 GB',
        }),
        width: 154,
        textScale: scale,
      );
      expectNoOverflow(tester);
      expect(find.text('₹12,34,567'), findsOneWidget);
    });
  }
}
