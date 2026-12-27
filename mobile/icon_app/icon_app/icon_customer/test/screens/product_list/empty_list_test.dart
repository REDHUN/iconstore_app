import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/product_list/product_list_screen.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/store_condition_scope.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import '../../support/components.dart';

typedef _Asked = ({int? collection, List<String> types, int? brand, String? q});

/// A shop with no phones that remembers what it was asked for.
class _EmptyShop implements ShopRepository {
  final asked = <_Asked>[];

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
      collection: collectionId,
      types: phoneTypes,
      brand: brandId,
      q: query,
    ));
    return {'items': const [], 'brands': const [], 'has_more': false};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _oldMessage = 'Nothing here yet. Try another brand or category.';

/// Opens [list] over a page called Home, on the iCON Renewed tab.
Future<_EmptyShop> _open(
  WidgetTester tester,
  ProductListScreen list, {
  double width = designWidth,
  double textScale = 1,
}) async {
  final shop = _EmptyShop();
  setupDependencies();
  sl.unregister<ShopRepository>();
  sl.registerSingleton<ShopRepository>(shop);
  sl<StoreConditionScope>().setLayout('store_home_renewed');
  addTearDown(sl<StoreConditionScope>().clear);

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => CartState(),
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => list),
            ),
            child: const Text('Home'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Home'));
  await _settle(tester);
  return shop;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('an empty collection offers the whole tab, not filters', (
    tester,
  ) async {
    final shop = await _open(
      tester,
      const ProductListScreen(collectionId: 149, title: 'Camera phones'),
    );
    expect(find.text('Camera phones'), findsOneWidget);
    expect(find.text('No phones here yet.'), findsOneWidget);
    expect(find.text('Clear filters'), findsNothing);
    expect(find.text(_oldMessage), findsNothing);
    expect(shop.asked.single.collection, 149);

    await tester.tap(find.text('See all phones'));
    await _settle(tester);
    expect(find.text('All phones'), findsOneWidget);
    expect(shop.asked.last.collection, isNull);
    expect(shop.asked.last.types, ['refurbished'], reason: 'the same tab');

    // Nothing is left out of this list, so there is no more to offer.
    expect(find.text('No phones here yet.'), findsOneWidget);
    expect(find.text('See all phones'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Back'));
    await _settle(tester);
    expect(find.text('Home'), findsOneWidget, reason: 'not the empty list');
  });

  testWidgets('with a filter on, today\'s message stays', (tester) async {
    final shop = await _open(
      tester,
      const ProductListScreen(collectionId: 149, brandId: 7),
    );
    expect(find.text(_oldMessage), findsOneWidget);
    expect(find.text('No phones here yet.'), findsNothing);

    await tester.tap(find.text('Clear filters'));
    await _settle(tester);
    expect(shop.asked.last.brand, isNull);
    expect(shop.asked.last.collection, 149, reason: 'still the same list');
    expect(find.text('No phones here yet.'), findsOneWidget);
  });

  testWidgets('a price limit is a filter too', (tester) async {
    await _open(tester, const ProductListScreen(maxPrice: 10000));
    expect(find.text(_oldMessage), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  testWidgets('with a search on, it says what was searched for', (
    tester,
  ) async {
    await _open(
      tester,
      const ProductListScreen(collectionId: 149, query: 'fold'),
    );
    expect(find.text('Nothing matched “fold”.'), findsOneWidget);
    expect(find.text('No phones here yet.'), findsNothing);
  });

  testWidgets('it fits a small phone with large text', (tester) async {
    await _open(
      tester,
      const ProductListScreen(collectionId: 149, title: 'Long battery phones'),
      width: narrowWidth,
      textScale: 1.6,
    );
    expect(find.text('See all phones'), findsOneWidget);
    expectNoOverflow(tester);
  });
}
