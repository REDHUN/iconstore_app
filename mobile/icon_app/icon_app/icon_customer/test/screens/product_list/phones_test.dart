import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/listing_picture.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/product_list/phone_budget.dart';
import 'package:icon_customer/screens/product_list/product_list_screen.dart';
import 'package:icon_customer/screens/product_list/product_list_view_model.dart';
import 'package:icon_customer/screens/product_list/widgets/phones_brands.dart';
import 'package:icon_customer/screens/search/search_filters.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/store_condition_scope.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:icon_customer/ui/components/product_card.dart';
import 'package:provider/provider.dart';

import '../../support/components.dart';
import '../../support/market.dart' show marketPhoto;

typedef _Asked = ({
  int page,
  String? q,
  int? brand,
  int? category,
  int? collection,
  String? type,
  double? min,
  double? max,
  String sort,
});

const _brands = [
  {'id': 1, 'name': 'Apple'},
  {'id': 2, 'name': 'Samsung'},
  {'id': 3, 'name': 'Google'},
];

Map<String, dynamic> _phone(int id, {Map<String, dynamic> also = const {}}) => {
  'id': id,
  'name': id.isEven ? 'Samsung Galaxy S$id' : 'Apple iPhone $id',
  'brand': id.isEven ? 'Samsung' : 'Apple',
  'price': 1000.0 * id,
  'new_price': 0.0,
  'saving_pct': 0,
  'phone_type': 'new',
  'phone_type_label': 'Brand New',
  'variant_count': 1,
  'in_stock': true,
  'image': 'p$id',
  'image_is_cutout': true,
  'colors': _colours(3),
  ...also,
};

List<Map<String, dynamic>> _colours(int count) => [
  for (var i = 0; i < count; i++)
    {'id': i, 'name': 'Colour $i', 'color': '#22446$i', 'in_stock': true},
];

/// A shop that remembers what it was asked for.
class _Shop implements ShopRepository {
  final asked = <_Asked>[];
  List<Map<String, dynamic>> phones;

  /// What the server says there are. Null is an older server, that says nothing.
  int? total;
  bool more;

  /// Holds the answers back, or makes them fail.
  Completer<void>? wait;
  bool fails = false;

  _Shop({List<Map<String, dynamic>>? phones, this.total = 6, this.more = false})
    : phones = phones ?? [for (var i = 11; i < 17; i++) _phone(i)];

  @override
  Future<Map<String, dynamic>> fetchProducts({
    int page = 1,
    String? query,
    String? phoneType,
    List<String> phoneTypes = const [],
    int? brandId,
    int? categoryId,
    int? collectionId,
    double? minPrice,
    double? maxPrice,
    String sort = 'featured',
  }) async {
    asked.add((
      page: page,
      q: query,
      brand: brandId,
      category: categoryId,
      collection: collectionId,
      type: phoneType,
      min: minPrice,
      max: maxPrice,
      sort: sort,
    ));
    await wait?.future;
    if (fails) throw Exception('no');
    return {
      'items': [
        for (final p in phones) {...p, 'id': (p['id'] as int) + page * 100},
      ],
      'brands': _brands,
      'has_more': more && page == 1,
      'total': ?total,
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_Shop> _open(
  WidgetTester tester,
  ProductListScreen page, {
  _Shop? shop,
  Size size = const Size(designWidth, 915),
  double textScale = 1,
  bool settle = true,
}) async {
  final fake = shop ?? _Shop();
  setupDependencies();
  sl.unregister<ShopRepository>();
  sl.registerSingleton<ShopRepository>(fake);
  sl<StoreConditionScope>().setLayout('store_home');
  addTearDown(sl<StoreConditionScope>().clear);
  ListingPicture.picture = (_) => MemoryImage(marketPhoto);
  addTearDown(ListingPicture.reset);

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => CartState(),
      child: MaterialApp(theme: buildAppTheme(), home: page),
    ),
  );
  if (settle) await _settle(tester);
  return fake;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.tap(what);
  await _settle(tester);
}

Finder _said(String words) => find.bySemanticsLabel(words);

Finder _brand(String name) =>
    find.descendant(of: find.byType(PhonesBrands), matching: find.text(name));

/// The heading of the page, which is the only one of its size.
String _title(WidgetTester tester) {
  final titles = tester
      .widgetList<Text>(find.byType(Text))
      .where((t) => t.style?.fontSize == 26);
  return titles.single.data!;
}

void main() {
  setUpAll(loadAppFonts);

  group('the title', () {
    testWidgets('of a brand follows the brand that is chosen', (tester) async {
      final shop = await _open(
        tester,
        const ProductListScreen(brandId: 2, title: 'Samsung'),
      );
      expect(_title(tester), 'Samsung');
      expect(shop.asked.single.brand, 2);

      await _tap(tester, _brand('Apple'));
      expect(_title(tester), 'Apple');
      expect(shop.asked.last.brand, 1);

      await _tap(tester, _brand('All'));
      expect(_title(tester), 'All phones');
      expect(shop.asked.last.brand, isNull);
    });

    testWidgets('of all phones is the one it was opened with, or the brand', (
      tester,
    ) async {
      await _open(tester, const ProductListScreen(title: 'New arrivals'));
      expect(_title(tester), 'New arrivals');
      await _tap(tester, _brand('Google'));
      expect(_title(tester), 'Google');
      await _tap(tester, _brand('All'));
      expect(_title(tester), 'New arrivals');
    });

    for (final (what, page) in [
      (
        'a collection',
        const ProductListScreen(collectionId: 9, title: 'Camera phones'),
      ),
      (
        'a category',
        const ProductListScreen(categoryId: 9, title: 'Camera phones'),
      ),
      (
        'a budget',
        const ProductListScreen(
          minPrice: 20000,
          maxPrice: 35000,
          title: 'Camera phones',
        ),
      ),
      (
        'a condition',
        const ProductListScreen(
          phoneType: 'refurbished',
          title: 'Camera phones',
        ),
      ),
    ]) {
      testWidgets('of $what stays, whatever brand is chosen', (tester) async {
        final shop = await _open(tester, page);
        expect(_title(tester), 'Camera phones');
        await _tap(tester, _brand('Apple'));
        expect(_title(tester), 'Camera phones');
        expect(shop.asked.last.brand, 1);
        await _tap(tester, _brand('All'));
        expect(_title(tester), 'Camera phones');
      });
    }

    testWidgets('of a budget goes with the budget', (tester) async {
      await _open(
        tester,
        const ProductListScreen(maxPrice: 20000, title: 'Under 20k'),
      );
      expect(_title(tester), 'Under 20k');
      await _tap(tester, _said('Take off Under ₹20,000'));
      expect(_title(tester), 'All phones');
    });
  });

  group('the number of phones', () {
    testWidgets('is the one of the server', (tester) async {
      await _open(tester, const ProductListScreen(), shop: _Shop(total: 48));
      expect(find.text('48 phones'), findsOneWidget);
    });

    testWidgets('one is not "phones"', (tester) async {
      await _open(tester, const ProductListScreen(), shop: _Shop(total: 1));
      expect(find.text('1 phone'), findsOneWidget);
    });

    testWidgets('a server that does not say has them counted', (tester) async {
      await _open(
        tester,
        const ProductListScreen(),
        shop: _Shop(total: null, more: true),
      );
      expect(find.text('6+ phones'), findsOneWidget);
    });
  });

  group('sorting', () {
    for (final MapEntry(:key, :value)
        in ProductListViewModel.sortOptions.entries.skip(1)) {
      testWidgets('by "$value"', (tester) async {
        final shop = await _open(tester, const ProductListScreen(brandId: 2));
        await _tap(tester, _said('Sort by, Featured'));
        expect(find.text('Sort by'), findsOneWidget);
        expect(
          tester.getSemantics(_said('Featured')),
          isSemantics(isSelected: true, isInMutuallyExclusiveGroup: true),
        );

        await _tap(tester, find.text(value));
        expect(find.text('Sort by'), findsNothing);
        expect(shop.asked.last.sort, key);
        expect(shop.asked.last.brand, 2);
        expect(_said('Sort by, $value'), findsOneWidget);
      });
    }

    testWidgets('the one that is on, and Close, ask nothing', (tester) async {
      final shop = await _open(tester, const ProductListScreen());
      await _tap(tester, _said('Sort by, Featured'));
      await _tap(tester, _said('Featured'));
      expect(find.text('Sort by'), findsNothing);
      await _tap(tester, _said('Sort by, Featured'));
      await _tap(tester, _said('Close'));
      expect(find.text('Sort by'), findsNothing);
      expect(shop.asked, hasLength(1));
    });

    testWidgets('from far down starts at the top again', (tester) async {
      await _open(tester, const ProductListScreen(), shop: _Shop(total: 6));
      final page = find.byType(CustomScrollView);
      await tester.drag(page, const Offset(0, -400));
      await _settle(tester);
      expect(_brand('All').hitTestable(), findsNothing);
      await _tap(tester, _said('Sort by, Featured'));
      await _tap(tester, find.text('Newest'));
      expect(_brand('All').hitTestable(), findsOneWidget);
    });
  });

  group('filters', () {
    testWidgets('a range is sent, shown, and taken off', (tester) async {
      final shop = await _open(
        tester,
        const ProductListScreen(brandId: 2, query: 'galaxy'),
        shop: _Shop(total: 6),
      );
      await _tap(tester, _said('Sort by, Featured'));
      await _tap(tester, find.text('Price: low to high'));

      await _tap(tester, _said('Filters'));
      expect(find.text('Sort by'), findsNothing);
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('Budget'), findsOneWidget);
      for (final band in BudgetBand.all) {
        expect(_said(band.label), findsOneWidget);
      }
      // Known already: the page has asked for it.
      expect(find.text('Show 6 phones'), findsOneWidget);
      expect(shop.asked, hasLength(2));

      shop.total = 4;
      await _tap(tester, _said('Under ₹50,000'));
      expect(find.text('Show 4 phones'), findsOneWidget);
      const kept = (
        page: 1,
        q: 'galaxy',
        brand: 2,
        category: null,
        collection: null,
        type: null,
        min: null,
        max: 49999.0,
        sort: 'price_asc',
      );
      expect(shop.asked.last, kept);

      await _tap(tester, find.text('Show 4 phones'));
      expect(find.text('Budget'), findsNothing);
      expect(shop.asked.last, kept);
      expect(find.text('4 phones'), findsOneWidget);
      expect(_said('Filters, 1 on'), findsOneWidget);

      shop.total = 6;
      await _tap(tester, _said('Take off Under ₹50,000'));
      expect(shop.asked.last.max, isNull);
      expect(shop.asked.last.brand, 2);
      expect(shop.asked.last.q, 'galaxy');
      expect(shop.asked.last.sort, 'price_asc');
      expect(_said('Filters'), findsOneWidget);
      expect(_said('Take off Under ₹50,000'), findsNothing);
    });

    testWidgets('the highest range has no end', (tester) async {
      final shop = await _open(tester, const ProductListScreen());
      await _tap(tester, _said('Filters'));
      await _tap(tester, _said('₹50,000 and above'));
      expect(shop.asked.last.min, 50000);
      expect(shop.asked.last.max, isNull);
    });

    testWidgets('one is chosen at a time, and a second tap takes it off', (
      tester,
    ) async {
      final shop = await _open(tester, const ProductListScreen());
      bool chosen(String label) => tester
          .getSemantics(_said(label))
          .getSemanticsData()
          .flagsCollection
          .isSelected
          .toBoolOrNull()!;

      await _tap(tester, _said('Filters'));
      await _tap(tester, _said('Under ₹10,000'));
      await _tap(tester, _said('Under ₹30,000'));
      expect(chosen('Under ₹10,000'), isFalse);
      expect(chosen('Under ₹30,000'), isTrue);

      await _tap(tester, _said('Under ₹30,000'));
      expect(chosen('Under ₹30,000'), isFalse);

      await _tap(tester, _said('Under ₹20,000'));
      await _tap(tester, _said('Clear'));
      expect(chosen('Under ₹20,000'), isFalse);
      expect(find.text('Budget'), findsOneWidget, reason: 'it stays open');

      // Nothing chosen, as before: nothing to ask again.
      final before = shop.asked.length;
      await _tap(tester, find.text('Show 6 phones'));
      expect(shop.asked, hasLength(before));
    });

    testWidgets('Close changes nothing', (tester) async {
      final shop = await _open(tester, const ProductListScreen());
      await _tap(tester, _said('Filters'));
      await _tap(tester, _said('Under ₹20,000'));
      final before = shop.asked.length;
      await _tap(tester, _said('Close'));
      expect(shop.asked, hasLength(before));
      expect(_said('Filters'), findsOneWidget);
    });

    testWidgets('no number while it is asked for, or when that fails', (
      tester,
    ) async {
      final shop = await _open(tester, const ProductListScreen());
      await _tap(tester, _said('Filters'));
      shop.wait = Completer();
      await _tap(tester, _said('Under ₹20,000'));
      expect(find.text('Show phones'), findsOneWidget);

      shop.fails = true;
      shop.wait!.complete();
      shop.wait = null;
      await _settle(tester);
      expect(find.text('Show phones'), findsOneWidget);

      // It can still be used.
      shop.fails = false;
      await _tap(tester, find.text('Show phones'));
      expect(_said('Filters, 1 on'), findsOneWidget);
      expect(shop.asked.last.max, 19999);
    });

    testWidgets('an answer that comes late is not the one of the next choice', (
      tester,
    ) async {
      final shop = await _open(tester, const ProductListScreen());
      await _tap(tester, _said('Filters'));
      final late = shop.wait = Completer();
      await _tap(tester, _said('Under ₹20,000'));
      shop
        ..wait = null
        ..total = 2;
      await _tap(tester, _said('Under ₹30,000'));
      expect(find.text('Show 2 phones'), findsOneWidget);
      shop.total = 9;
      late.complete();
      await _settle(tester);
      expect(find.text('Show 2 phones'), findsOneWidget);
    });

    testWidgets('with no phones the button is off', (tester) async {
      final shop = await _open(tester, const ProductListScreen());
      await _tap(tester, _said('Filters'));
      shop.total = 0;
      await _tap(tester, _said('Under ₹10,000'));
      expect(
        tester.getSemantics(_said('Show 0 phones')),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      await _tap(tester, find.text('Show 0 phones'));
      expect(find.text('Budget'), findsOneWidget);
    });

    testWidgets('a page opened for a range shows it', (tester) async {
      final shop = await _open(
        tester,
        const ProductListScreen(
          minPrice: 20000,
          maxPrice: 35000,
          title: '20k to 35k',
        ),
      );
      expect(find.text('₹20,000 to ₹35,000'), findsOneWidget);
      expect(shop.asked.single.min, 20000);
      expect(shop.asked.single.max, 35000);

      await _tap(tester, _said('Filters, 1 on'));
      // On the page and in the sheet.
      expect(find.text('₹20,000 to ₹35,000'), findsNWidgets(2));
      await _tap(tester, _said('Under ₹15,000'));
      await _tap(tester, find.text('Show 6 phones'));
      expect(shop.asked.last.min, isNull);
      expect(shop.asked.last.max, 14999);
      expect(find.text('₹20,000 to ₹35,000'), findsNothing);
      expect(_said('Take off Under ₹15,000'), findsOneWidget);
    });

    testWidgets('"Clear filters" takes the budget off too', (tester) async {
      final shop = await _open(
        tester,
        const ProductListScreen(maxPrice: 10000, query: 'fold'),
        shop: _Shop(phones: [], total: 0),
      );
      await _tap(tester, find.text('Clear filters'));
      expect(shop.asked.last.max, isNull);
      expect(shop.asked.last.q, '');
      expect(_said('Filters'), findsOneWidget);
    });

    test('a range is one choice whichever way it ends', () {
      expect(PhoneBudget.of(null, 20000), PhoneBudget.of(0, 19999));
      expect(PhoneBudget.of(0, 0), isNull);
      expect(PhoneBudget.of(20000, null)!.label, '₹20,000 and above');
      expect(PhoneBudget.of(null, 25000)!.label, 'Up to ₹25,000');
      for (final band in BudgetBand.all) {
        expect(PhoneBudget.band(band).label, band.label);
      }
    });
  });

  testWidgets('the second page has the brand, the budget and the sorting', (
    tester,
  ) async {
    final shop = await _open(
      tester,
      const ProductListScreen(
        brandId: 2,
        minPrice: 50000,
        initialSort: 'price_asc',
      ),
      shop: _Shop(total: 12, more: true),
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await _settle(tester);
    expect(shop.asked, hasLength(2));
    expect(shop.asked.last, (
      page: 2,
      q: '',
      brand: 2,
      category: null,
      collection: null,
      type: null,
      min: 50000.0,
      max: null,
      sort: 'price_asc',
    ));
    expect(find.text('12 phones'), findsOneWidget);
  });

  group('a phone', () {
    Future<void> show(WidgetTester tester, List<Map<String, dynamic>> phones) =>
        _open(tester, const ProductListScreen(), shop: _Shop(phones: phones));

    /// The dots of the colours on the card of [name].
    int dots(WidgetTester tester, String name) => find
        .descendant(
          of: find.ancestor(
            of: find.text(name),
            matching: find.byType(ProductCard),
          ),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == AppPhones.dot &&
                w.decoration is BoxDecoration,
          ),
        )
        .evaluate()
        .length;

    testWidgets('has its brand over its name only among other brands', (
      tester,
    ) async {
      await show(tester, [_phone(11), _phone(12)]);
      expect(find.text('iPhone 11'), findsOneWidget);
      expect(find.text('Galaxy S12'), findsOneWidget);
      expect(find.text('Samsung'), findsNWidgets(2), reason: 'and in the row');
      expect(
        _said('Samsung Galaxy S12, Brand New, ₹12,000, in 3 colours'),
        findsOneWidget,
      );
    });

    testWidgets('of one brand has no brand on it', (tester) async {
      await show(tester, [_phone(12), _phone(14)]);
      expect(find.text('Galaxy S12'), findsOneWidget);
      expect(find.text('Samsung'), findsOneWidget, reason: 'in the row');
    });

    testWidgets('that is sold out offers to tell', (tester) async {
      await show(tester, [
        _phone(12, also: {'in_stock': false, 'saving_pct': 12}),
      ]);
      expect(find.text('Sold out'), findsOneWidget);
      expect(find.text('Notify me'), findsOneWidget);
      expect(find.text('₹12,000'), findsNothing);
      expect(find.text('12% Off'), findsNothing);
      expect(
        _said('Samsung Galaxy S12, Brand New, sold out, in 3 colours'),
        findsOneWidget,
      );
    });

    testWidgets('with an old price has it struck through', (tester) async {
      await show(tester, [
        _phone(12, also: {'new_price': 15000.0, 'saving_pct': 20}),
        _phone(14),
      ]);
      expect(find.text('20% Off'), findsOneWidget);
      final was = tester.widget<Text>(find.text('₹15,000'));
      expect(was.style!.decoration, TextDecoration.lineThrough);
      expect(
        tester.getTopLeft(find.text('₹12,000')).dy,
        tester.getTopLeft(find.text('₹14,000')).dy,
      );
    });

    testWidgets('of several prices says "From", and no old one', (
      tester,
    ) async {
      await show(tester, [
        _phone(12, also: {'new_price': 15000.0, 'variant_count': 4}),
      ]);
      expect(find.text('From'), findsOneWidget);
      expect(find.text('₹15,000'), findsNothing);
    });

    testWidgets('without colours, and with seven', (tester) async {
      await show(tester, [
        _phone(12, also: {'colors': <dynamic>[]}),
        _phone(14, also: {'colors': _colours(7)}),
      ]);
      expect(dots(tester, 'Galaxy S12'), 0);
      final shown = dots(tester, 'Galaxy S14');
      expect(shown, inInclusiveRange(1, AppPhones.dots));
      expect(find.text('+${7 - shown}'), findsOneWidget);
    });

    testWidgets('with a rating has it in place of the colours', (tester) async {
      await show(tester, [
        _phone(12, also: {'rating': 4.5}),
      ]);
      expect(find.text('4.5'), findsOneWidget);
      expect(dots(tester, 'Galaxy S12'), 0);
    });

    testWidgets('beside one with a long name is as high, price beside price', (
      tester,
    ) async {
      await show(tester, [
        _phone(12, also: {'name': 'Samsung Galaxy Z Fold7 Ultra Edition'}),
        _phone(14),
        _phone(16),
      ]);
      final cards = find.byType(ProductCard);
      expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(1)));
      expect(
        tester.getSize(cards.at(2)).height,
        lessThan(tester.getSize(cards.at(0)).height),
        reason: 'the next row has no long name',
      );
      expect(
        tester.getTopLeft(find.text('₹12,000')).dy,
        tester.getTopLeft(find.text('₹14,000')).dy,
      );
    });
  });

  testWidgets('the chosen brand is in view when the page opens', (
    tester,
  ) async {
    await _open(
      tester,
      const ProductListScreen(brandId: 3, title: 'Google'),
      size: const Size(narrowWidth, 640),
    );
    final card = tester.getRect(_brand('Google'));
    expect(card.left, greaterThan(0));
    expect(card.right, lessThan(narrowWidth));
  });

  testWidgets('on its side the title is scrolled away, the search is not', (
    tester,
  ) async {
    await _open(
      tester,
      const ProductListScreen(title: 'All phones'),
      size: const Size(915, 412),
    );
    expect(find.text('All phones').hitTestable(), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -150));
    await _settle(tester);
    expect(find.text('All phones').hitTestable(), findsNothing);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
  });

  testWidgets('from 160% on there is one phone in a row', (tester) async {
    await _open(tester, const ProductListScreen(), textScale: 1.5);
    final cards = find.byType(ProductCard);
    expect(
      tester.getTopLeft(cards.at(0)).dy,
      tester.getTopLeft(cards.at(1)).dy,
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    await _settle(tester);
    expect(
      tester.getTopLeft(cards.at(1)).dy,
      greaterThan(tester.getBottomLeft(cards.at(0)).dy),
    );
  });

  for (final (name, size, scale) in [
    ('a small phone', const Size(narrowWidth, 640), 1.0),
    ('a small phone with large text', const Size(narrowWidth, 640), 2.0),
    ('a phone on its side', const Size(915, 412), 1.0),
  ]) {
    testWidgets('all of it fits $name', (tester) async {
      await _open(
        tester,
        const ProductListScreen(brandId: 2, minPrice: 20000, maxPrice: 35000),
        size: size,
        textScale: scale,
      );
      expectNoOverflow(tester);
      await _tap(tester, _said('Filters, 1 on'));
      expectNoOverflow(tester);
      expect(_said('Close').hitTestable(), findsOneWidget);
      expect(_said('Show 6 phones').hitTestable(), findsOneWidget);
      await _tap(tester, _said('Close'));
      await tester.ensureVisible(_said('Sort by, Featured'));
      await _tap(tester, _said('Sort by, Featured'));
      expectNoOverflow(tester);
      expect(_said('Close').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('grey cards while the phones are on their way', (tester) async {
    final shop = _Shop()..wait = Completer();
    await _open(tester, const ProductListScreen(), shop: shop, settle: false);
    await tester.pump();
    expect(find.byType(ProductCard), findsNothing);
    expectNoOverflow(tester);
    shop.wait!.complete();
    await _settle(tester);
    expect(find.byType(ProductCard), findsWidgets);
  });
}
