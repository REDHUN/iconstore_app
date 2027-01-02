import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/auth_repository.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/product_details/product_details_screen.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

/// What a server from before "Notify me" answers: a web page, with no code.
ApiException noSuchPage() =>
    ApiException('Unexpected server response (404).', status: 404);

/// The shop as the product page sees it.
class FakeShop implements ShopRepository {
  Map<String, dynamic> product;

  /// What the list endpoint returns. Null is a list that fails.
  List<Map<String, dynamic>>? others;

  /// The variants this customer is waiting for, or what the server says instead.
  final Set<int> waiting = {};
  Object? alertsError;
  Object? askError;

  /// Every alert call, in order: "ask 11", "cancel 11".
  final calls = <String>[];
  String? listedType;

  FakeShop(this.product, {this.others = const []});

  @override
  Future<Map<String, dynamic>> fetchProductDetail(int productId) async =>
      // Through JSON, for lists of the loose kind the app really gets.
      jsonDecode(jsonEncode(product)) as Map<String, dynamic>;

  @override
  Future<bool> isOnboardingComplete() async => false;
  @override
  Future<int> getActiveService() async => 0;
  @override
  Future<int> getNavStyle() async => 0;

  @override
  Future<List<int>> fetchStockAlerts() async {
    if (alertsError case final e?) throw e;
    return waiting.toList();
  }

  @override
  Future<void> createStockAlert(int productId) async {
    calls.add('ask $productId');
    if (askError case final e?) throw e;
    waiting.add(productId);
  }

  @override
  Future<void> cancelStockAlert(int productId) async {
    calls.add('cancel $productId');
    waiting.remove(productId);
  }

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
    listedType = phoneType;
    return {'items': others ?? (throw noSuchPage())};
  }

  @override
  Future<Map<String, dynamic>?> keptAppTheme() async => null;

  @override
  Future<Map<String, dynamic>> fetchAppTheme() async => {'theme': null};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuth implements AuthRepository {
  @override
  final bool googleOn = true;
  @override
  final bool smsOn = false;

  @override
  bool hasToken;
  FakeAuth({this.hasToken = true});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const storageId = 1;
const colourId = 2;

/// One phone in two sizes and two colours, shaped as `/shop/products/<id>` sends
/// it. The variants are 11 (64 GB Black), 12 (64 GB White), 13 (128 GB Black)
/// and 14 (128 GB White); [inStock] says which can be bought.
Map<String, dynamic> productDetail({
  String name = 'Apple iPhone 11',
  Set<int> inStock = const {11},
  bool? cutout = true,
  List<String> images = const ['https://example.test/main.png'],
  Map<int, String> variantImages = const {},
  Map<String, dynamic> specs = const {},
  List<Map<String, dynamic>> attributes = const [],
}) {
  Map<String, dynamic> photos(List<String> urls) => {
    'image': urls.isEmpty ? null : urls.first,
    'images': urls,
    if (cutout != null)
      'gallery': [
        for (final u in urls) {'url': u, 'cutout': cutout},
      ],
  };
  Map<String, dynamic> variant(int id, int storage, int colour, num price) => {
    'product_id': id,
    'value_ids': [storage, colour],
    'price': price,
    'in_stock': inStock.contains(id),
    ...photos([?variantImages[id]]),
  };
  return {
    'id': 7,
    'name': name,
    'price': 17999,
    'new_price': 64900,
    'phone_type': 'new',
    'phone_type_label': 'Brand New',
    'warranty_months': 12,
    ...photos(images),
    'specs': specs,
    'attributes': [
      {
        'id': storageId,
        'name': 'Storage',
        'values': [
          {'id': 101, 'name': '64 GB', 'color': null, 'price_extra': 0},
          {'id': 102, 'name': '128 GB', 'color': null, 'price_extra': 2400},
        ],
      },
      {
        'id': colourId,
        'name': 'Colour',
        'values': [
          {'id': 201, 'name': 'Black', 'color': '#1F1F1F', 'price_extra': 0},
          {'id': 202, 'name': 'White', 'color': '#F5F5F5', 'price_extra': 0},
        ],
      },
      ...attributes,
    ],
    'variants': [
      variant(11, 101, 201, 17999),
      variant(12, 101, 202, 17999),
      variant(13, 102, 201, 20399),
      variant(14, 102, 202, 20399),
    ],
  };
}

/// Opens the product page the way the app does, on top of [under].
Future<CartState> pumpProductPage(
  WidgetTester tester,
  FakeShop shop, {
  FakeAuth? auth,
  double width = 412,
  double height = 2600,
  double textScale = 1,
  bool reducedMotion = false,
  Widget? under,
  Object? heroTag,
}) async {
  setupDependencies();
  if (sl.isRegistered<ShopRepository>()) sl.unregister<ShopRepository>();
  sl.registerSingleton<ShopRepository>(shop);

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reducedMotion);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final cart = CartState();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState(auth ?? FakeAuth())),
        ChangeNotifierProvider.value(value: cart),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: under ?? const SizedBox()),
      ),
    ),
  );
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(
        MaterialPageRoute<void>(
          builder: (_) => ProductScreen(productId: 7, heroTag: heroTag),
        ),
      );
  await settle(tester);
  return cart;
}

/// Lets what was started finish. Not `pumpAndSettle`: the soft lights loop.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}
