import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/shop/widgets/ranked_product_list_section.dart';
import 'package:icon_customer/screens/shop/widgets/top_sellers.dart';
import 'package:icon_customer/ui/components/components.dart';

import '../../support/components.dart';
import '../../support/home_layouts.dart';

Map<String, dynamic> _phone(
  int id,
  String name,
  String brand, {
  num price = 15999,
  int? salesRank,
  bool inStock = true,
  int variants = 3,
}) => {
  ...productPayload(
    id: id,
    name: name,
    price: price,
    newPrice: price * 2,
    savingPct: 38,
    variantCount: variants,
    inStock: inStock,
  ),
  'brand': brand,
  'storage': '128 GB',
  'rank': id,
  'sales_rank': salesRank,
};

Map<String, dynamic> _section(
  List<Map<String, dynamic>> phones, {
  Map<String, dynamic> config = const {},
}) => {
  'id': 9,
  'type': 'ranked_product_list',
  'title': 'Top Selling Devices',
  'subtitle': 'Popular picks',
  'action': {'type': 'collection', 'target_id': 3},
  'config': {'limit': 5, ...config},
  'products': phones,
};

final _four = [
  _phone(1, 'Apple iPhone 11', 'Apple', inStock: false, salesRank: 1),
  _phone(2, 'Xiaomi Redmi Note 13 Pro 5G (New)', 'Xiaomi'),
  _phone(3, 'Apple iPhone 15', 'Apple', price: 52999, salesRank: 2),
  _phone(4, 'Samsung Galaxy S24', 'Samsung', price: 45999),
];

double _top(WidgetTester tester, String words) =>
    tester.getTopLeft(find.text(words)).dy;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('one large card, then numbered rows, sold out last', (
    tester,
  ) async {
    await pumpSection(tester, _section(_four));
    expect(find.byType(TopSellers), findsOneWidget);
    final names = [
      'Xiaomi Redmi Note 13 Pro 5G',
      'Apple iPhone 15',
      'Samsung Galaxy S24',
      'Apple iPhone 11',
    ];
    for (var i = 1; i < names.length; i++) {
      expect(_top(tester, names[i]), greaterThan(_top(tester, names[i - 1])));
    }
    expect(
      [for (final n in '1234'.split('')) find.text(n).evaluate().length],
      [0, 1, 1, 1],
    );
    expect(find.text('Sold out'), findsOneWidget);
    expect(find.text('Notify me'), findsOneWidget);
    expect(find.text('38% off'), findsOneWidget, reason: 'the card only');
    expect(find.text('Popular picks'), findsNothing);
    final card = find.ancestor(
      of: find.text(names.first),
      matching: find.byType(ClipRRect),
    );
    expect(tester.getSize(card.first), const Size(372, 204));
  });

  testWidgets('"best seller" is said only when the orders say so', (
    tester,
  ) async {
    // Nobody has bought the Xiaomi, first though it stands.
    await pumpSection(tester, _section(_four));
    expect(find.textContaining('best seller'), findsNothing);

    await pumpSection(tester, _section([_four[2], _four[3]]));
    expect(find.text('No. 2 best seller'), findsOneWidget);

    await pumpSection(
      tester,
      _section([_phone(7, 'Nothing Phone (1)', 'Nothing', salesRank: 1)]),
    );
    expect(find.text('No. 1 best seller'), findsOneWidget);

    // A server from before the field.
    final old = _phone(7, 'Nothing Phone (1)', 'Nothing')..remove('sales_rank');
    await pumpSection(tester, _section([old]));
    expect(find.textContaining('best seller'), findsNothing);
    expect(find.text('Nothing Phone (1)'), findsOneWidget);
  });

  testWidgets('the tabs filter, and a phone keeps its number', (tester) async {
    await pumpSection(tester, _section(_four));
    await tester.tap(find.text('iPhone'));
    await tester.pumpAndSettle();
    expect(find.text('Samsung Galaxy S24'), findsNothing);
    expect(find.text('No. 2 best seller'), findsOneWidget);
    expect(find.text('4'), findsOneWidget, reason: 'iPhone 11, as on All');

    await tester.tap(find.text('Android'));
    await tester.pumpAndSettle();
    expect(find.text('Apple iPhone 15'), findsNothing);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('no tabs when there is only one kind', (tester) async {
    await pumpSection(tester, _section([_four[1], _four[3]]));
    expect(find.text('Android'), findsNothing);
  });

  testWidgets('a list that is all sold out still has its card', (tester) async {
    await pumpSection(tester, _section([_four.first]));
    expect(find.text('No. 1 best seller'), findsOneWidget);
    expect(find.text('Sold out'), findsOneWidget);
    expect(find.text('Notify me'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
    expectNoOverflow(tester);
  });

  testWidgets('ranking and savings can be switched off in the studio', (
    tester,
  ) async {
    await pumpSection(
      tester,
      _section(
        [_four[2], _four[3]],
        config: {'show_ranking': false, 'show_discount': false},
      ),
    );
    expect(find.text('2'), findsNothing);
    expect(find.textContaining('best seller'), findsNothing);
    expect(find.text('38% off'), findsNothing);
  });

  testWidgets('it is read out whole, and says a tab is chosen', (tester) async {
    await pumpSection(tester, _section(_four));
    expect(
      find.bySemanticsLabel(
        'Number 1, Xiaomi Redmi Note 13 Pro 5G, 128 GB, from ₹15,999, '
        '38 percent off',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'No. 1 best seller, Apple iPhone 11, 128 GB, Sold out, Notify me',
      ),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('All')),
      isSemantics(isSelected: true, isButton: true),
    );
  });

  for (final (width, scale) in [(360.0, 1.0), (360.0, 1.6), (412.0, 2.0)]) {
    testWidgets('nothing is cut off at $width, text $scale', (tester) async {
      await pumpSection(
        tester,
        _section([
          _phone(5, 'Samsung Galaxy S24 Ultra', 'Samsung', price: 129999),
          _phone(6, 'Apple iPhone 15 Pro Max', 'Apple', price: 159900),
          _phone(8, 'Apple iPhone 11', 'Apple', inStock: false),
        ]),
        width: width,
        textScale: scale,
      );
      expectNoOverflow(tester);
      for (final name in [
        'Samsung Galaxy S24 Ultra',
        'Apple iPhone 15 Pro Max',
      ]) {
        final p = tester.renderObject(find.text(name));
        expect((p as dynamic).didExceedMaxLines, isFalse, reason: name);
      }
    });
  }

  testWidgets('a page without the hero keeps the plain list', (tester) async {
    await pumpSection(tester, _section(_four), onSheet: null);
    expect(find.byType(TopSellers), findsNothing);
    expect(find.byType(RankedProductListSection), findsOneWidget);
    expect(find.byType(AppTabBar), findsOneWidget);
  });
}
