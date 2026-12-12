import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/colors/app_colors.dart';
import 'package:icon_customer/core/design.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/widgets/home_section_renderer.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:provider/provider.dart';

Widget _wrap(Widget child, {double width = 390, double textScale = 1.0}) {
  return ChangeNotifierProvider(
    create: (_) => CartState(),
    child: MaterialApp(
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        extensions: const [IconDesign.light],
      ),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 844),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

Map<String, dynamic> _sampleProduct(
  int id,
  String name,
  num price, {
  int? rank,
}) => {
  'id': id,
  'name': name,
  'price': price,
  'new_price': price + 10000,
  'saving_pct': 20,
  'storage': '128 GB',
  'condition_label': 'Refurbished',
  'in_stock': true,
  if (rank != null) 'rank': rank,
};

HomeSectionModel _section(
  String type, {
  String? title = 'Section Title',
  List<Map<String, dynamic>> products = const [],
  List<Map<String, dynamic>> items = const [],
  HomeSectionConfig config = const HomeSectionConfig(),
}) {
  return HomeSectionModel(
    id: 1,
    type: type,
    sequence: 10,
    title: title,
    config: config,
    products: products,
    items: items,
  );
}

void main() {
  test('design tokens match pure-white forest-green soft-lime palette', () {
    // The hexes now live in AppTokens, which the Store home design specifies;
    // AppColors delegates to it so the app cannot hold two brand greens.
    expect(AppColors.background, const Color(0xFFFFFFFF));
    expect(AppColors.primary, const Color(0xFF0E3B2C));
    expect(AppColors.accent, const Color(0xFFD7F171));
    expect(AppColors.textPrimary, const Color(0xFF111412));
    expect(AppColors.textSecondary, const Color(0xFF5F6B64));
    expect(AppColors.imageBackground, const Color(0xFFF4F5F2));
    expect(AppColors.border, const Color(0xFFE6E9E3));
  });

  test('HomeSectionRenderer supports all 5 new layout types', () {
    expect(
      HomeSectionRenderer.supportedTypes,
      containsAll(<String>[
        'compact_product_carousel',
        'ranked_product_list',
        'editorial_featured_collection',
        'compact_recently_viewed',
        'trust_indicators',
      ]),
    );
  });

  testWidgets('renders ranked_product_list with ranks, metadata, and price', (
    tester,
  ) async {
    final sec = _section(
      'ranked_product_list',
      title: 'Top Selling Devices',
      products: [
        _sampleProduct(1, 'Apple iPhone 15', 52999, rank: 1),
        _sampleProduct(2, 'Galaxy S24 Ultra', 82999, rank: 2),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        HomeSectionRenderer(
          section: sec,
          serverClockOffset: Duration.zero,
          recentlyViewed: const [],
          isWishlisted: (_) => false,
          onWishlist: (_, _) {},
          onProductTap: (_, _) {},
          onAction: (_) {},
        ),
      ),
    );
    expect(find.text('Top Selling Devices'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Apple iPhone 15'), findsOneWidget);
    expect(find.text('Galaxy S24 Ultra'), findsOneWidget);
    expect(find.text('128 GB · Refurbished'), findsNWidgets(2));
  });

  testWidgets('renders editorial_featured_collection hero + 2 mini cards', (
    tester,
  ) async {
    final sec = _section(
      'editorial_featured_collection',
      title: 'Best Selling iPhones',
      config: const HomeSectionConfig(editorialLabel: 'CUSTOMER FAVOURITE'),
      products: [
        _sampleProduct(1, 'iPhone 15', 52999),
        _sampleProduct(2, 'iPhone 12', 24999),
        _sampleProduct(3, 'iPhone 11', 18999),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        HomeSectionRenderer(
          section: sec,
          serverClockOffset: Duration.zero,
          recentlyViewed: const [],
          isWishlisted: (_) => false,
          onWishlist: (_, _) {},
          onProductTap: (_, _) {},
          onAction: (_) {},
        ),
      ),
    );
    expect(find.text('CUSTOMER FAVOURITE'), findsOneWidget);
    expect(find.text('iPhone 15'), findsOneWidget);
    expect(find.text('iPhone 12'), findsOneWidget);
    expect(find.text('iPhone 11'), findsOneWidget);
  });

  testWidgets('renders compact_recently_viewed and hides when empty', (
    tester,
  ) async {
    final sec = _section('compact_recently_viewed', title: 'Recently Viewed');
    await tester.pumpWidget(
      _wrap(
        HomeSectionRenderer(
          section: sec,
          serverClockOffset: Duration.zero,
          recentlyViewed: const [],
          isWishlisted: (_) => false,
          onWishlist: (_, _) {},
          onProductTap: (_, _) {},
          onAction: (_) {},
        ),
      ),
    );
    expect(find.text('Recently Viewed'), findsNothing);

    await tester.pumpWidget(
      _wrap(
        HomeSectionRenderer(
          section: sec,
          serverClockOffset: Duration.zero,
          recentlyViewed: [_sampleProduct(10, 'iPhone 14', 44999)],
          isWishlisted: (_) => false,
          onWishlist: (_, _) {},
          onProductTap: (_, _) {},
          onAction: (_) {},
        ),
      ),
    );
    expect(find.text('Recently Viewed'), findsOneWidget);
    expect(find.text('iPhone 14'), findsOneWidget);
  });

  testWidgets('renders trust_indicators and compact_product_carousel', (
    tester,
  ) async {
    final trust = _section(
      'trust_indicators',
      title: null,
      items: const [
        {'icon_name': 'warranty', 'title': '12-month warranty'},
        {'icon_name': 'delivery', 'title': 'Free delivery'},
      ],
    );
    final compact = _section(
      'compact_product_carousel',
      title: 'Quick Picks',
      products: [_sampleProduct(5, 'OnePlus 12R', 32999)],
    );
    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            HomeSectionRenderer(
              section: trust,
              serverClockOffset: Duration.zero,
              recentlyViewed: const [],
              isWishlisted: (_) => false,
              onWishlist: (_, _) {},
              onProductTap: (_, _) {},
              onAction: (_) {},
            ),
            HomeSectionRenderer(
              section: compact,
              serverClockOffset: Duration.zero,
              recentlyViewed: const [],
              isWishlisted: (_) => false,
              onWishlist: (_, _) {},
              onProductTap: (_, _) {},
              onAction: (_) {},
            ),
          ],
        ),
        width: 320,
        textScale: 1.2,
      ),
    );
    expect(find.text('12-month warranty'), findsOneWidget);
    expect(find.text('Free delivery'), findsOneWidget);
    expect(find.text('OnePlus 12R'), findsOneWidget);
  });

  testWidgets('unknown layout type falls back safely without crashing', (
    tester,
  ) async {
    final sec = _section('unknown_future_layout', title: 'Hidden');
    await tester.pumpWidget(
      _wrap(
        HomeSectionRenderer(
          section: sec,
          serverClockOffset: Duration.zero,
          recentlyViewed: const [],
          isWishlisted: (_) => false,
          onWishlist: (_, _) {},
          onProductTap: (_, _) {},
          onAction: (_) {},
        ),
      ),
    );
    expect(find.text('Hidden'), findsNothing);
  });
}
