import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'support/mock_network.dart';
import 'package:icon_customer/state/wishlist_controller.dart';
import 'package:icon_customer/common/widgets/design/icon_product.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/product_list/product_list_screen.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/shop_screen.dart';
import 'package:icon_customer/screens/shop/shop_view_model.dart';
import 'package:icon_customer/screens/shop/widgets/home_navigation.dart';
import 'package:icon_customer/screens/shop/widgets/home_section_renderer.dart';
import 'package:icon_customer/services/api_service.dart';
import 'package:icon_customer/services/preferences_service.dart';
import 'package:icon_customer/services/shop_service.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _sampleProduct({
  int id = 101,
  String name = 'Apple iPhone 14 (Refurbished)',
  num price = 42999,
  num newPrice = 79900,
  num savingPct = 46,
  String? storage = '128 GB',
  String? ram,
  int? batteryHealth = 92,
  double? rating,
  bool inStock = true,
  int warranty = 12,
}) => {
  'id': id,
  'name': name,
  // A real catalogue row has a photograph; one without is filtered off the
  // home screen, so a fixture without one would test the filter, not the
  // layout these cases are about.
  'image': 'https://cdn.example/phone.png',
  'price': price,
  'new_price': newPrice,
  'saving_pct': savingPct,
  'savings_amount': newPrice > price ? newPrice - price : 0,
  'phone_type': 'refurbished',
  'phone_type_label': 'Refurbished',
  'storage': storage,
  'ram': ram,
  'condition_label': 'Excellent',
  'battery_health': batteryHealth,
  'warranty_months': warranty,
  'rating': rating,
  'in_stock': inStock,
  'brand': 'Apple',
};

Map<String, dynamic> _fullDynamicHomePayload({int version = 12}) {
  final futureEnd = DateTime.now()
      .toUtc()
      .add(const Duration(hours: 6))
      .toIso8601String();
  final pastStart = DateTime.now()
      .toUtc()
      .subtract(const Duration(hours: 1))
      .toIso8601String();
  final expiredEnd = DateTime.now()
      .toUtc()
      .subtract(const Duration(minutes: 5))
      .toIso8601String();

  return {
    'schema_version': 1,
    'layout_version': version,
    'layout_key': 'store_home',
    'platform': 'all',
    'min_app_version': '1.0.0',
    'server_time': DateTime.now().toUtc().toIso8601String(),
    'cache_ttl': 300,
    'sections': [
      {
        'id': 1,
        'type': 'announcement_strip',
        'sequence': 10,
        'title': 'Free delivery & 12-month warranty across India',
        'config': {
          'bg_color': '#EDF3F0',
          'text_color': '#0D3225',
          'icon': 'verified_user',
        },
        'action': {'type': 'products', 'title': 'All phones'},
      },
      {
        'id': 2,
        'type': 'banner_carousel',
        'sequence': 20,
        'config': {
          'auto_scroll': true,
          'interval_seconds': 5,
          'aspect_ratio': 2.0,
        },
        'items': [
          {
            'id': 1,
            'type': 'content',
            'badge': 'ICON SALE',
            'headline': 'Certified Phones up to 50% off',
            'cta_label': 'Shop now',
            'bg_color': '#0D3225',
            'text_color': '#FFFFFF',
            'action': {'type': 'collection', 'target_id': 5, 'title': 'Deals'},
          },
        ],
      },
      {
        'id': 3,
        'type': 'product_carousel',
        'sequence': 30,
        'title': 'Deals of the Day',
        'collection_id': 5,
        'config': {
          'card_style': 'discount',
          'limit': 10,
          'show_view_all': true,
        },
        'action': {
          'type': 'collection',
          'target_id': 5,
          'title': 'Deals of the Day',
        },
        'products': [_sampleProduct(id: 101)],
      },
      {
        'id': 4,
        'type': 'mixed_category_grid',
        'sequence': 40,
        'title': 'Shop by Category',
        'config': {
          'row_pattern': [2, 3],
          'show_view_all': true,
        },
        'action': {'type': 'products', 'title': 'All phones'},
        'items': [
          {
            'title': 'Apple iPhones',
            'bg_color': '#E9E4F7',
            'row_group': 1,
            'tile_size': 'large',
            'action': {'type': 'category', 'target_id': 1, 'title': 'Apple'},
          },
          {
            'title': 'Samsung Galaxy',
            'bg_color': '#DDE8FA',
            'row_group': 1,
            'tile_size': 'large',
            'action': {'type': 'category', 'target_id': 2, 'title': 'Samsung'},
          },
          {
            'title': 'OnePlus',
            'bg_color': '#E2F3EC',
            'row_group': 2,
            'tile_size': 'small',
            'action': {'type': 'category', 'target_id': 3, 'title': 'OnePlus'},
          },
          {
            'title': 'Under ₹15K',
            'bg_color': '#FFEEDF',
            'row_group': 2,
            'tile_size': 'small',
            'action': {
              'type': 'price_range',
              'max_price': 15000,
              'title': 'Under ₹15K',
            },
          },
          {
            'title': 'Flagships',
            'bg_color': '#F2FBD6',
            'row_group': 2,
            'tile_size': 'small',
            'action': {
              'type': 'price_range',
              'min_price': 40000,
              'title': 'Flagships',
            },
          },
        ],
      },
      {
        'id': 5,
        'type': 'countdown_sale',
        'sequence': 50,
        'title': 'Live Flash Sale',
        'campaign': {
          'id': 1,
          'name': 'Live Flash',
          'badge_text': 'FLASH SALE',
          'date_start': pastStart,
          'date_end': futureEnd,
        },
        'config': {'card_style': 'discount', 'limit': 6},
        'products': [_sampleProduct(id: 102, name: 'Galaxy S23')],
      },
      {
        'id': 6,
        'type': 'countdown_sale',
        'sequence': 55,
        'title': 'Expired Flash Sale Should Hide',
        'campaign': {
          'id': 2,
          'name': 'Expired',
          'date_start': pastStart,
          'date_end': expiredEnd,
        },
        'products': [_sampleProduct(id: 103, name: 'Should Not Render')],
      },
      {
        'id': 7,
        'type': 'budget_grid',
        'sequence': 60,
        'title': 'Shop by Budget',
        'config': {'columns': 3, 'aspect_ratio': 1.45},
        'items': [
          {
            'title': 'Under ₹10,000',
            'subtitle': 'Essential',
            'bg_color': '#EDF3F0',
            'action': {
              'type': 'price_range',
              'max_price': 10000,
              'title': 'Under ₹10,000',
            },
          },
          {
            'title': 'Under ₹15,000',
            'subtitle': 'Best value',
            'bg_color': '#F2FBD6',
            'action': {
              'type': 'price_range',
              'max_price': 15000,
              'title': 'Under ₹15,000',
            },
          },
          {
            'title': 'Above ₹50,000',
            'subtitle': 'Flagships',
            'bg_color': '#E9E4F7',
            'action': {
              'type': 'price_range',
              'min_price': 50000,
              'title': 'Above ₹50,000',
            },
          },
        ],
      },
      {
        'id': 8,
        'type': 'featured_product',
        'sequence': 70,
        'title': 'Featured Offer',
        'items': [
          {
            'badge_text': 'TOP PICK',
            'product': _sampleProduct(id: 104, name: 'Pixel 8 Pro'),
          },
        ],
      },
      {
        'id': 9,
        'type': 'brand_grid',
        'sequence': 80,
        'title': 'Shop by Brand',
        'config': {'columns': 4, 'limit': 8},
        'items': [
          {
            'id': 1,
            'brand_id': 1,
            'title': 'Apple',
            'action': {'type': 'brand', 'target_id': 1, 'title': 'Apple'},
          },
          {
            'id': 2,
            'brand_id': 2,
            'title': 'Samsung',
            'action': {'type': 'brand', 'target_id': 2, 'title': 'Samsung'},
          },
        ],
      },
      {
        'id': 10,
        'type': 'promotional_strip',
        'sequence': 90,
        'title': 'Trade in your old phone for instant credit',
        'subtitle': 'Check instant quote',
        'action': {'type': 'screen', 'screen': 'sell'},
      },
      {
        'id': 11,
        'type': 'large_promo_banner',
        'sequence': 100,
        'title': 'Certified Refurbished',
        'subtitle': '50+ quality checks',
        'config': {
          'badge_text': 'iCON ASSURED',
          'price_text': 'From ₹12,999',
          'cta_label': 'Explore',
        },
        'action': {
          'type': 'condition',
          'phone_type': 'refurbished',
          'title': 'Refurbished',
        },
      },
      {
        'id': 12,
        'type': 'video_carousel',
        'sequence': 110,
        'title': 'Video Reviews',
        'items': [
          {
            'id': 1,
            'title': 'iPhone 14 Review',
            'video_duration': '0:45',
            'video_url': 'https://example.com/review.mp4',
            'product': _sampleProduct(id: 105, name: 'iPhone 14'),
          },
        ],
      },
      {
        'id': 13,
        'type': 'product_grid',
        'sequence': 120,
        'title': 'Refurbished Devices',
        'config': {'columns': 2, 'card_style': 'standard', 'limit': 4},
        'products': [_sampleProduct(id: 106, name: 'OnePlus 12')],
      },
      {
        'id': 14,
        'type': 'trust_benefits',
        'sequence': 130,
        'items': [
          {'icon_name': 'warranty', 'title': '12-month warranty'},
          {'icon_name': 'tested', 'title': '50+ quality checks'},
        ],
      },
      {
        'id': 15,
        'type': 'spacer_divider',
        'sequence': 140,
        'config': {'divider_height': 16, 'show_divider_line': true},
      },
      {
        'id': 16,
        'type': 'future_unsupported_widget',
        'sequence': 150,
        'title': 'Should be skipped safely',
      },
    ],
  };
}

class _MockHomeApi extends ApiService {
  bool failAll = false;
  Map<String, dynamic> Function()? homeBuilder;
  final recordedQueries = <String, Map<String, dynamic>>{};

  @override
  Future<dynamic> get(String path, [Map<String, dynamic>? query]) async {
    recordedQueries[path] = Map<String, dynamic>.from(query ?? {});
    if (failAll) throw ApiException('Offline', code: 'network', status: 0);
    if (path == '/home') {
      return homeBuilder != null ? homeBuilder!() : _fullDynamicHomePayload();
    }
    if (path == '/home/version') {
      return {'schema_version': 1, 'layout_version': 13, 'cache_ttl': 300};
    }
    if (path == '/shop/products') {
      return {
        'items': [_sampleProduct()],
        'brands': [],
        'has_more': false,
      };
    }
    throw ApiException('Not found', code: 'not_found', status: 404);
  }
}

/// The renderer needs somewhere to read wishlist state from; these cases
/// never change it.
final _wishlist = WishlistController();

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'HomeLayoutResponse parses valid, missing, and malformed configs safely',
    () {
      final parsed = HomeLayoutResponse.fromJson(
        _fullDynamicHomePayload(version: 7),
      );
      expect(parsed.schemaVersion, 1);
      expect(parsed.layoutVersion, 7);
      expect(parsed.sections.length, 16);

      // Malformed config values clamp cleanly without throwing
      final badSection = HomeSectionModel.fromJson({
        'id': '99',
        'type': null,
        'sequence': 'abc',
        'config': {
          'columns': -5,
          'limit': 999,
          'aspect_ratio': -1,
          'interval_seconds': 0,
        },
        'action': 'not-a-map',
      });
      expect(badSection.id, 99);
      expect(badSection.type, 'unknown');
      expect(badSection.config.columns, 1);
      expect(badSection.config.limit, 50);
      expect(badSection.config.aspectRatio, 0.2);
      expect(badSection.config.intervalSeconds, 2);
      expect(badSection.action.type, 'none');
    },
  );

  test(
    'ShopViewModel loads cache immediately, updates from server, and preserves cache offline',
    () async {
      final api = _MockHomeApi();
      final repo = ShopRepository(ShopService(api), PreferencesService());

      // Pre-populate cache with v10
      final cachedV10 = HomeLayoutResponse.fromJson(
        _fullDynamicHomePayload(version: 10),
      );
      await repo.saveCachedDynamicHome(cachedV10);

      // 1. Offline start still renders cached v10 without error
      api.failAll = true;
      final vmOffline = ShopViewModel(repository: repo);
      addTearDown(vmOffline.dispose);
      await vmOffline.load();
      expect(vmOffline.hasDynamicLayout, isTrue);
      expect(vmOffline.layout!.layoutVersion, 10);
      expect(vmOffline.error, isNull);
      expect(vmOffline.fromCache, isTrue);

      // 2. Online refresh upgrades to v12 and persists cache
      api.failAll = false;
      await vmOffline.load(forceRefresh: true);
      expect(vmOffline.layout!.layoutVersion, 12);
      expect(vmOffline.fromCache, isFalse);

      final reRead = await repo.getCachedDynamicHome();
      expect(reRead?.layoutVersion, 12);
    },
  );

  test('ShopViewModel sets error when offline and no cache exists', () async {
    final api = _MockHomeApi()..failAll = true;
    final repo = ShopRepository(ShopService(api), PreferencesService());
    final vm = ShopViewModel(repository: repo);
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.hasContent, isFalse);
    expect(vm.error, isNotNull);
  });

  testWidgets(
    'IconProductCard hides unavailable fields and renders all styles',
    (tester) async {
      final sparseProduct = {
        'id': 1,
        'name': 'Basic Phone',
        'price': 9999,
        'new_price': 0,
        'saving_pct': 0,
        'warranty_months': 0,
        'rating': null,
        'in_stock': true,
      };

      for (final style in IconProductCardStyle.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: SizedBox(
                width:
                    style == IconProductCardStyle.horizontal ||
                        style == IconProductCardStyle.featured
                    ? 360
                    : 180,
                height: IconProductCard.heightForStyle(style),
                child: IconProductCard(product: sparseProduct, style: style),
              ),
            ),
          ),
        );
        expect(find.text('Basic Phone'), findsOneWidget);
        expect(find.text('₹9,999'), findsOneWidget);
        expect(find.textContaining('% off'), findsNothing);
        expect(find.textContaining('warranty'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'HomeSectionRenderer renders supported sections, hides expired countdown, and skips unknown',
    (tester) async {
      final layout = HomeLayoutResponse.fromJson(_fullDynamicHomePayload());
      NavActionModel? tappedAction;

      await tester.pumpWidget(
        MultiProvider(
          providers: [ChangeNotifierProvider(create: (_) => CartState())],
          child: MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final sec in layout.sections)
                      HomeSectionRenderer(
                        section: sec,
                        serverClockOffset: layout.serverClockOffset,
                        recentlyViewed: const [],
                        wishlist: _wishlist,
                        onProductTap: (_, _) {},
                        onAction: (a) => tappedAction = a,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Free delivery & 12-month warranty across India'),
        findsOneWidget,
      );
      expect(find.text('Deals of the Day'), findsOneWidget);
      expect(find.text('Shop by Category'), findsOneWidget);
      expect(find.text('Live Flash Sale'), findsOneWidget);
      // Expired campaign must NOT render
      expect(find.text('Expired Flash Sale Should Hide'), findsNothing);
      // Unknown section type must be skipped safely
      expect(find.text('Should be skipped safely'), findsNothing);
      expect(find.text('Shop by Budget'), findsOneWidget);
      expect(find.text('Under ₹10,000'), findsOneWidget);
      expect(find.text('Shop by Brand'), findsOneWidget);
      expect(find.text('12-month warranty'), findsOneWidget);

      await tester.ensureVisible(find.text('Under ₹10,000'));
      await tester.tap(find.text('Under ₹10,000'));
      expect(tappedAction?.type, 'price_range');
      expect(tappedAction?.maxPrice, 10000);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeNavigator navigates to price-filtered ProductListScreen and blocks unsafe URLs',
    (tester) async {
      final client = MockAdapter(
        (r) async => ResponseBody.fromString(
          jsonEncode({
            'ok': true,
            'data': {'items': [], 'brands': [], 'has_more': false, 'total': 0},
          }),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        ),
      );

      await runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthState()),
              ChangeNotifierProvider(create: (_) => CartState()),
              ChangeNotifierProvider(create: (_) => MarketState()),
            ],
            child: MaterialApp(
              theme: buildTheme(),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Column(
                    children: [
                      ElevatedButton(
                        onPressed: () => HomeNavigator.handleAction(
                          context,
                          const NavActionModel(
                            type: 'price_range',
                            maxPrice: 15000,
                            title: 'Under ₹15,000',
                          ),
                        ),
                        child: const Text('Budget'),
                      ),
                      ElevatedButton(
                        onPressed: () => HomeNavigator.handleAction(
                          context,
                          const NavActionModel(
                            type: 'url',
                            url: 'javascript:alert(1)',
                          ),
                        ),
                        child: const Text('UnsafeUrl'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        // Unsafe URL is ignored without crashing
        await tester.tap(find.text('UnsafeUrl'));
        await tester.pump();
        expect(find.byType(ProductListScreen), findsNothing);

        // Budget navigation opens ProductListScreen with maxPrice filter
        await tester.tap(find.text('Budget'));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }
        final listScreen = tester.widget<ProductListScreen>(
          find.byType(ProductListScreen),
        );
        expect(listScreen.maxPrice, 15000);
        expect(listScreen.title, 'Under ₹15,000');
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets('Image failure fallback renders cleanly without throwing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 180,
            height: IconProductCard.gridExtent,
            child: IconProductCard(
              product: {
                ..._sampleProduct(),
                'image': 'http://127.0.0.1:1/nonexistent.png',
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  group('Dynamic ShopScreen responsive layouts', () {
    final client = MockAdapter((r) async {
      final path = r.uri.path.replaceFirst('/api/v1', '');
      if (path == '/home') {
        return ResponseBody.fromString(
          jsonEncode({'ok': true, 'data': _fullDynamicHomePayload()}),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      }
      return ResponseBody.fromString(
        jsonEncode({'ok': true, 'data': {}}),
        200,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
    });

    for (final entry in {
      'small phone': const Size(320, 640),
      'phone': const Size(390, 844),
      'large phone': const Size(430, 932),
      'tablet': const Size(834, 1112),
    }.entries) {
      testWidgets('renders server-driven home on ${entry.key}', (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await runWithClient(() async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (_) => AuthState()),
                ChangeNotifierProvider(create: (_) => CartState()),
                ChangeNotifierProvider(create: (_) => MarketState()),
              ],
              child: MaterialApp(
                theme: buildTheme(),
                home: MediaQuery(
                  data: MediaQueryData(
                    size: entry.value,
                    textScaler: const TextScaler.linear(1.2),
                    padding: const EdgeInsets.only(top: 44, bottom: 28),
                  ),
                  child: const ShopScreen(),
                ),
              ),
            ),
          );
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 60));
          }
          expect(find.text('Deals of the Day'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Shop by Category'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Shop by Category'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }, () => client);
      });
    }
  });
}
