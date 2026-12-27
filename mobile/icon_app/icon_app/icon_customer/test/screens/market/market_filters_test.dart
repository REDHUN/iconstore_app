import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/market/market_view_model.dart';
import 'package:icon_customer/state/market_state.dart';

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
}
