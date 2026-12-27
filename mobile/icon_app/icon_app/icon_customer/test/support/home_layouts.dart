import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/shop_screen.dart';
import 'package:icon_customer/screens/shop/widgets/home_section_renderer.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/store_header.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import 'components.dart';

/// The home page on a layout written by the test, with no server.

/// A banner section exactly as a server from before the redesign sends it: no
/// `display_style`, no `image_fit`.
Map<String, dynamic> bannerSection({
  Map<String, dynamic> config = const {},
  List<Map<String, dynamic>>? items,
}) => {
  'id': 1,
  'type': 'banner_carousel',
  'config': {'aspect_ratio': 2.0, 'interval_seconds': 5, ...config},
  'items':
      items ??
      [
        {
          'id': 11,
          'headline': 'Look closer',
          'subtitle': 'The new flagships are here.',
          'cta_label': 'Shop now',
          'action': {'type': 'products'},
        },
        {
          'id': 12,
          'headline': 'A warmer finish',
          'subtitle': "See this season's new colours.",
          'cta_label': 'See colours',
          'action': {'type': 'none'},
        },
        {'id': 13, 'headline': 'Find your next phone'},
      ],
};

Map<String, dynamic> heroSection({List<Map<String, dynamic>>? items}) =>
    bannerSection(config: {'display_style': 'hero_card'}, items: items);

/// Every section of the new design, in the order and the shape the server sends
/// for the Brand New tab, below the hero.
List<Map<String, dynamic>> newSections() => [
  {
    'id': 2,
    'type': 'brand_grid',
    'title': 'Shop by Brand',
    'action': {'type': 'products'},
    'config': {'display_style': 'rail', 'view_all_label': 'View all'},
    'items': [
      for (final (i, name) in ['Apple', 'Samsung', 'OnePlus'].indexed)
        {
          'id': i + 1,
          'title': name,
          'action': {'type': 'brand', 'target_id': i + 1},
        },
    ],
  },
  {
    'id': 3,
    'type': 'product_carousel',
    'title': 'Just Landed',
    'action': {'type': 'products'},
    'config': {'view_all_label': 'See all'},
    'products': [
      {
        ...productPayload(
          id: 1,
          phoneType: 'new',
          name: 'Apple iPhone 15',
          colors: [sampleColours.first],
        ),
        'card_tint': '#FBE8DB',
        'glow': 'orange',
        'image_is_cutout': true,
      },
      {
        ...productPayload(
          id: 2,
          phoneType: 'new',
          name: 'Samsung Galaxy S24 Ultra 5G Titanium Violet',
          colors: sampleColours,
        ),
        'card_tint': null,
        'glow': null,
        'image_is_cutout': false,
      },
      {
        ...productPayload(
          id: 3,
          phoneType: 'new',
          name: 'OnePlus N6',
          inStock: false,
        ),
        'card_tint': '#DFEDE2',
        'glow': 'green',
        'image_is_cutout': false,
      },
    ],
  },
  {
    'id': 4,
    'type': 'mixed_category_grid',
    'title': 'Shop by Category',
    'action': {'type': 'products'},
    'config': {
      'row_pattern': [2, 3],
      'view_all_label': 'See all',
    },
    'items': [
      for (final (title, subtitle, glow) in [
        ('Apple iPhones', 'Certified & tested', 'orange'),
        ('Samsung Galaxy', 'Flagship & M series', 'lilac'),
        ('OnePlus', null, 'green'),
        ('Galaxy A', null, 'mint'),
        ('OPPO', null, null),
      ])
        {
          'title': title,
          'subtitle': subtitle,
          'glow': glow,
          'bg_color': '#FBE8DB',
          'action': {'type': 'search', 'query': title},
        },
    ],
  },
  {
    'id': 5,
    'type': 'budget_grid',
    'title': 'Shop by Budget',
    'config': {'display_style': 'steps'},
    'items': [
      for (final (words, amount, most) in [
        ('Under', '₹10k', 10000),
        ('₹10k to', '₹20k', 20000),
        ('₹20k to', '₹35k', 35000),
        ('Above', '₹35k', null),
      ])
        {
          'title': amount,
          'subtitle': words,
          'action': {'type': 'price_range', 'max_price': ?most},
        },
    ],
  },
  {
    'id': 6,
    'type': 'mixed_category_grid',
    'title': 'Find Your Kind of Phone',
    'config': {'display_style': 'feature'},
    'items': [
      for (final (title, subtitle) in [
        ('Camera', 'For photos and video'),
        ('Battery', 'To last all day'),
        ('Gaming', 'Fast and smooth'),
      ])
        {
          'title': title,
          'subtitle': subtitle,
          'glow': null,
          'action': {'type': title == 'Camera' ? 'none' : 'products'},
        },
    ],
  },
  {
    'id': 7,
    'type': 'trust_benefits',
    'config': {'show_header': false},
    'items': [
      {'title': 'Up to 12-month warranty', 'icon_name': 'warranty'},
      {'title': '15 quality checks', 'icon_name': 'tested'},
      {'title': '7-day replacement', 'icon_name': 'replacement'},
      {'title': 'Free delivery', 'icon_name': 'delivery'},
    ],
  },
  checksSection(),
  serviceSection(),
];

Map<String, dynamic> checksSection({
  Map<String, dynamic> config = const {},
  Map<String, dynamic> action = const {'type': 'products'},
}) => {
  'id': 8,
  'type': 'quality_checks',
  'title': "15 checks before it's yours",
  'subtitle': 'Tap a point to see how we renew a phone.',
  'image_url': 'https://example.test/checks.png',
  'action': action,
  'config': {
    'points': [
      [0.22, 0.14],
      [0.65, 0.54],
      [0.23, 0.65],
      [0.88, 0.35],
    ],
    'cta_label': 'See all checks',
    ...config,
  },
  'items': [
    {'title': 'Cameras', 'subtitle': 'Every lens is tested for focus.'},
    {
      'title': 'Screen',
      'subtitle':
          'We look for marks and dead pixels, and test touch across the '
          'whole screen.',
    },
    {'title': 'Battery', 'subtitle': 'Battery health is measured.'},
    {'title': 'Buttons', 'subtitle': 'Every button is tested.'},
  ],
};

Map<String, dynamic> serviceSection({List<Map<String, dynamic>>? items}) => {
  'id': 9,
  'type': 'service_links',
  'title': 'More from iCON',
  'config': <String, dynamic>{},
  'items':
      items ??
      [
        {
          'title': 'Sell your old phone',
          'subtitle': "See what it's worth before you upgrade.",
          'cta_label': 'Check its value',
          'image_url': 'https://example.test/sell.png',
          'action': {'type': 'screen', 'screen': 'sell'},
        },
        {
          'title': 'Repair',
          'subtitle': 'Screens, batteries and more',
          'icon_name': 'build',
          'action': {'type': 'screen', 'screen': 'repair'},
        },
        {
          'title': 'Market',
          'subtitle': 'Pre-owned phones from sellers',
          'icon_name': 'local_offer',
          'action': {'type': 'screen', 'screen': 'market'},
        },
      ],
};

/// The same page from a server of before the redesign: the fields the new looks
/// are chosen by are not there, and neither are the two new sections.
List<Map<String, dynamic>> oldSections() => [
  for (final s in newSections())
    if (s['type'] != 'quality_checks' && s['type'] != 'service_links')
      {
        ...s,
        'config': {...s['config'] as Map}..remove('display_style'),
        for (final list in ['items', 'products'])
          if (s[list] != null)
            list: [
              for (final e in s[list] as List)
                {...e as Map<String, dynamic>}..removeWhere(
                  (key, _) => const {
                    'glow',
                    'card_tint',
                    'image_is_cutout',
                  }.contains(key),
                ),
            ],
      },
];

/// Draws one section as the renderer would, and reports what was tapped.
Future<List<NavActionModel>> pumpSection(
  WidgetTester tester,
  Map<String, dynamic> section, {
  double width = 412,
  double textScale = 1,
  bool reducedMotion = false,
  int? onSheet = 1,
}) async {
  final opened = <NavActionModel>[];
  await pumpComponent(
    tester,
    SingleChildScrollView(
      child: HomeSectionRenderer(
        section: HomeSectionModel.fromJson(section),
        serverClockOffset: Duration.zero,
        onProductTap: (_, _) {},
        onAction: opened.add,
        onSheet: onSheet,
      ),
    ),
    width: width,
    height: 1200,
    textScale: textScale,
    reducedMotion: reducedMotion,
    palette: AppPalette.midnightNavyTangerineLight,
    padding: EdgeInsets.zero,
  );
  return opened;
}

class _FixedHome implements ShopRepository {
  final List<Map<String, dynamic>> sections;

  /// By layout key, so that the two condition tabs can have a header each.
  final Map<String, Object?> headers;
  _FixedHome(this.sections, [this.headers = const {}]);

  @override
  Future<HomeLayoutResponse?> getCachedDynamicHome() async => null;

  @override
  Future<HomeLayoutResponse> fetchDynamicHome({
    String? platform,
    String? appVersion,
    String layoutKey = 'store_home',
  }) async => HomeLayoutResponse.fromJson({
    'layout_key': layoutKey,
    'header': headers[layoutKey],
    'sections': sections,
  }, fetchedAtUtc: DateTime.now().toUtc());

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is not served in tests');
}

Future<void> pumpHome(
  WidgetTester tester,
  List<Map<String, dynamic>> sections, {
  double width = 412,
  double height = 915,
  double textScale = 1,
  bool reducedMotion = false,
  int bagCount = 0,
  ValueChanged<int>? onSelectSection,
  Object? header,
  Object? renewedHeader,
  double statusBar = 36,
}) async {
  setupDependencies();
  sl.unregister<ShopRepository>();
  sl.registerSingleton<ShopRepository>(
    _FixedHome(sections, {
      'store_home': header,
      'store_home_renewed': renewedHeader,
    }),
  );
  // One for the whole app, and so it would still wear the last test's.
  sl<StoreHeader>().value = null;

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  tester.view.padding = FakeViewPadding(top: statusBar);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reducedMotion);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final cart = CartState();
  if (bagCount > 0) {
    cart.add(CartItem(productId: 1, name: 'A phone', price: 1, qty: bagCount));
  }
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: cart,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: ShopScreen(onSelectSection: onSelectSection ?? (_) {}),
      ),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
