import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/product_price.dart';
import 'package:icon_customer/screens/search/search_filters.dart';
import 'package:icon_customer/screens/search/widgets/search_empty_state.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

/// A phone that sells for ₹62,999 and cost ₹79,900 new.
final _phone = productPayload(price: 62999, newPrice: 79900);

Map<String, dynamic> _section(String type, Map<String, dynamic> product) => {
  'id': 5,
  'type': type,
  'title': 'Phones',
  'products': [product],
};

void main() {
  setUpAll(loadAppFonts);

  group('the rule', () {
    test('price is what the phone sells for, new_price is its MRP', () {
      expect(sellingPriceOf(_phone), 62999);
      expect(mrpOf(_phone), 79900);
    });

    test('an MRP that saves nothing is no MRP', () {
      for (final mrp in [0, 50000, 62999]) {
        final phone = productPayload(price: 62999, newPrice: mrp);
        expect(sellingPriceOf(phone), 62999, reason: 'new_price $mrp');
        expect(mrpOf(phone), isNull, reason: 'new_price $mrp');
      }
    });

    test('a phone sent without one still has its price', () {
      final phone = productPayload(price: 62999)..remove('new_price');
      expect(sellingPriceOf(phone), 62999);
      expect(mrpOf(phone), isNull);
    });

    test('an MRP never stands in for a price that is missing', () {
      final phone = productPayload(newPrice: 79900)..remove('price');
      expect(sellingPriceOf(phone), 0);
      expect(mrpOf(phone), isNull);
    });
  });

  // The home rail draws the tinted card, the grid the white one, and the ranked
  // list a row of its own.
  for (final type in [
    'product_carousel',
    'product_grid',
    'ranked_product_list',
  ]) {
    group(type, () {
      testWidgets('shows the selling price and strikes the MRP', (
        tester,
      ) async {
        await pumpSection(tester, _section(type, _phone), onSheet: null);
        expect(find.text('₹62,999'), findsOneWidget);
        expect(find.text('₹79,900'), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('₹62,999')), findsWidgets);
        expectNoOverflow(tester);
      });

      testWidgets('shows only the price when there is no MRP', (tester) async {
        final phone = productPayload(price: 62999, newPrice: 0, savingPct: 0);
        await pumpSection(tester, _section(type, phone), onSheet: null);
        expect(find.text('₹62,999'), findsOneWidget);
        expect(find.text('₹0'), findsNothing);
      });

      testWidgets('a "From" price has no MRP beside it', (tester) async {
        final phone = productPayload(
          price: 62999,
          newPrice: 79900,
          variantCount: 3,
        );
        await pumpSection(tester, _section(type, phone), onSheet: null);
        expect(find.text('From'), findsOneWidget);
        expect(find.text('₹62,999'), findsOneWidget);
        expect(find.text('₹79,900'), findsNothing);
      });

      testWidgets('both prices fit a narrow phone with large text', (
        tester,
      ) async {
        await pumpSection(
          tester,
          _section(type, productPayload(price: 129999, newPrice: 159900)),
          width: 360,
          textScale: 1.6,
          onSheet: null,
        );
        expect(find.text('₹1,29,999'), findsOneWidget);
        expect(find.text('₹1,59,900'), findsOneWidget);
        expectNoOverflow(tester);
      });
    });
  }

  testWidgets('a card reads its price and its MRP out the right way round', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      SizedBox(width: 180, height: 420, child: ProductCard(product: _phone)),
    );
    expect(
      find.bySemanticsLabel(RegExp('₹62,999, was ₹79,900, 21 percent off')),
      findsOneWidget,
    );
  });

  group('search', () {
    test('a budget is measured against the selling price', () {
      final phone = productPayload(price: 18500, newPrice: 32000);
      SearchFilters under(int amount) => const SearchFilters.empty().toggle(
        SearchFacet.budget,
        BudgetBand.all.firstWhere((b) => b.max == amount).label,
      );
      expect(under(20000).admits(phone), isTrue);
      expect(under(15000).admits(phone), isFalse);
    });

    testWidgets('the phones offered instead show the selling price', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        SizedBox(
          height: 700,
          child: SearchEmptyState(
            query: 'iphone',
            filterCount: 1,
            popular: [_phone],
            onClearFilters: () {},
            onEditSearch: () {},
            onOpenProduct: (_) {},
          ),
        ),
      );
      expect(find.text('₹62,999'), findsOneWidget);
      expect(find.text('₹79,900'), findsNothing);
    });
  });
}
