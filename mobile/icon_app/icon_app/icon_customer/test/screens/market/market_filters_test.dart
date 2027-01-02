import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/market/market_view_model.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/ui/components/app_glyph.dart';

import '../../support/market.dart';

/// What is asked of the shop with each filter, and the number on the filter
/// button.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeMarket shop;
  late BrowseListingsViewModel page;

  setUp(() async {
    shop = FakeMarket([ad(1)]);
    page = BrowseListingsViewModel(
      marketState: MarketState(shop),
      repository: shop,
    );
    addTearDown(page.dispose);
    await page.load(reset: true);
  });

  test('nothing chosen is no number', () {
    expect(page.filterCount, 0);
    expect(shop.lastAsked['brand_id'], isNull);
  });

  final each = <String, (void Function(), Map<String, dynamic>)>{
    'a brand': (() => page.toggleBrand(2), {'brand_id': 2}),
    'a condition': (() => page.toggleCondition('good'), {'condition': 'good'}),
    'a price': (
      () => page.toggleBudget(10000, 20000),
      {'min_price': 10000, 'max_price': 20000},
    ),
    'inspected phones': (() => page.toggleInspected(), {'inspected': '1'}),
    'a bill and a box': (
      () => page.toggleBillAndBox(),
      {'has_bill': '1', 'has_box': '1'},
    ),
  };
  for (final MapEntry(key: name, value: (press, asked)) in each.entries) {
    test('$name is one filter, and pressed again it is off', () async {
      press();
      await pumpEventQueue();
      expect(page.filterCount, 1);
      for (final MapEntry(:key, :value) in asked.entries) {
        expect(shop.lastAsked[key], value);
      }
      press();
      await pumpEventQueue();
      expect(page.filterCount, 0);
      for (final key in asked.keys) {
        expect(shop.lastAsked[key], isNull);
      }
    });
  }

  test('two are two, and clearing them leaves none', () async {
    page
      ..toggleBrand(1)
      ..toggleBillAndBox();
    await pumpEventQueue();
    expect(page.filterCount, 2);
    page.clearAllFilters();
    await pumpEventQueue();
    expect(page.filterCount, 0);
  });

  test('the order and the typed words are not filters', () async {
    page.setSort('price_asc');
    page.searchController.text = 'iphone';
    await page.load(reset: true);
    expect(page.filterCount, 0);
    expect(shop.lastAsked['sort'], 'price_asc');
    expect(shop.lastAsked['q'], 'iphone');
  });

  test(
    'two filters pressed one after the other do not fill the list twice',
    () async {
      page
        ..toggleBrand(1)
        ..toggleInspected();
      await pumpEventQueue();
      expect(page.items, hasLength(1));
    },
  );

  test('coming back from a phone keeps the list when the shop fails', () async {
    shop.fails = Exception('no internet');
    await page.refresh();
    expect(page.items, hasLength(1));
    expect(page.error, isNull);
  });

  testWidgets('"Alert saved" is not an error', (tester) async {
    final (:page, market: _) = await pumpMarket(tester, shop, loggedIn: true);
    page.toggleBrand(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Save alert'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Alert saved: Apple near you'), findsOneWidget);
    Finder icon(AppGlyph glyph) => find.descendant(
      of: find.byType(SnackBar),
      matching: find.byWidgetPredicate((w) => w is AppIcon && w.glyph == glyph),
    );
    expect(icon(AppGlyph.check), findsOneWidget);

    shop.fails = Exception('no internet');
    await tester.tap(find.text('Save alert'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(icon(AppGlyph.alert), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
}
