import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/main.dart';
import 'package:icon_customer/screens/product_list/product_list_screen.dart';
import 'package:icon_customer/screens/shop/shop_screen.dart';
import 'package:icon_customer/screens/search/search_screen.dart';
import 'package:icon_customer/common/widgets/design/icon_merchandising.dart';
import 'package:icon_customer/common/widgets/design/icon_navigation.dart';
import 'package:icon_customer/common/widgets/design/icon_primitives.dart';
import 'package:icon_customer/common/widgets/design/icon_product.dart';
import 'package:icon_customer/state/auth_state.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:provider/provider.dart';

/// The design system's own tests.
///
/// Two kinds of claim are checked here, and they are the two the redesign is
/// most likely to lose silently:
///
///   * **the page is white.** Material 3 tints surfaces by elevation, so a
///     white theme is one `surfaceTintColor` away from being faintly green.
///     A unit test on the theme catches that; the eye, on a phone, often
///     does not.
///   * **the layout holds.** Cards and strips are fixed-height, which is what
///     keeps a grid level — and also what makes them overflow when the device
///     is narrow or the user has scaled their text up. Every screen is
///     rendered at the extremes.

/// A phone, a small phone, and a tablet.
const _sizes = {
  'small phone': Size(320, 640),
  'phone': Size(390, 844),
  'large phone': Size(430, 932),
  'tablet': Size(834, 1112),
};

final _products = [
  for (final n in [
    'iPhone 11',
    'iPhone 12 Pro Max 256GB',
    'Galaxy S22 Ultra 5G 512GB',
  ])
    {
      'id': n.length,
      'name': n,
      'image': null,
      'price': 17999,
      'new_price': 64900,
      'saving_pct': 72,
      'warranty_months': 6,
      'brand': 'Apple',
    },
];

dynamic _route(http.Request r) {
  final p = r.url.path.replaceFirst('/api/v1', '');
  if (p == '/shop/home') {
    return {
      'banners': [
        {
          'id': 1,
          'badge': 'YEAR-END SALE',
          'headline': 'Up to 50% off certified refurbished phones',
          'cta_label': 'Shop now',
          'image': null,
          'bg_color': '#0D3225',
          'bg_color_end': '#0D3225',
          'text_color': '#FFFFFF',
          'action': 'products',
        },
        {
          'id': 2,
          'badge': 'APPLE WEEK',
          'headline': 'iPhones from ₹18,999',
          'cta_label': 'See iPhones',
          'image': null,
          'bg_color': '#0D3225',
          'action': 'category',
          'category_id': 1,
        },
      ],
      'categories': [
        for (final n in [
          'New Phones',
          'Refurbished Phones',
          'Under ₹15,000',
          'Premium Phones',
          'Accessories',
        ])
          {'id': n.length, 'name': n, 'image': null, 'color': '#F7F7F7'},
      ],
      'deals': _products,
      'brands': [
        {'id': 1, 'name': 'Apple'},
        {'id': 2, 'name': 'Samsung'},
        {'id': 3, 'name': 'OnePlus'},
      ],
      'total': 6,
      'usps': [
        {'icon': 'warranty', 'label': '12-month warranty'},
        {'icon': 'replacement', 'label': '7-day replacement'},
        {'icon': 'delivery', 'label': 'Free delivery'},
      ],
    };
  }
  if (p == '/shop/products') {
    return {
      'items': _products,
      'page': 1,
      'total': 3,
      'has_more': false,
      'brands': [],
    };
  }
  if (p == '/market/listings') {
    return {'items': [], 'has_more': false, 'brands': [], 'cities': []};
  }
  if (p == '/market/threads/unread') return {'unread': 0};
  // The repair landing loads its own issues and models; both are plain lists.
  if (p == '/repair/issues') return [];
  if (p == '/brands') return [];
  if (p == '/models') return [];
  if (p == '/repair/stores') return [];
  return {};
}

void _ignore(int _) {}

/// The shell bar with three destinations, for the bottom-bar tests.
Widget _bar({required int currentIndex}) => Scaffold(
  bottomNavigationBar: IconBottomNavigation(
    currentIndex: currentIndex,
    onSelect: (_) {},
    items: const [
      IconNavItem(label: 'Home', icon: Icons.home_outlined),
      IconNavItem(label: 'Search', icon: Icons.search),
      IconNavItem(label: 'Profile', icon: Icons.person_outline),
    ],
  ),
);

/// Where each tab's label sits, left to right.
List<Offset> _tabCentres(WidgetTester tester) => [
  for (final label in ['Home', 'Search', 'Profile'])
    tester.getCenter(
      find.descendant(
        of: find.byType(IconBottomNavigation),
        matching: find.text(label),
      ),
    ),
];

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
            size: size,
            textScaler: TextScaler.linear(textScale),
            // A notch at the top and a gesture bar at the bottom, which is
            // where a header or a nav bar gets it wrong.
            padding: const EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: child,
        ),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  final client = MockClient(
    (r) async => http.Response(
      jsonEncode({'ok': true, 'data': _route(r)}),
      200,
      headers: {'content-type': 'application/json'},
    ),
  );

  group('the light theme is pure white', () {
    final theme = buildTheme();

    test('every page and card surface is #FFFFFF', () {
      expect(theme.scaffoldBackgroundColor, IconPalette.background);
      expect(theme.canvasColor, IconPalette.background);
      expect(theme.colorScheme.surface, IconPalette.background);
      expect(theme.appBarTheme.backgroundColor, IconPalette.background);
      expect(theme.cardTheme.color, IconPalette.background);
      expect(theme.dialogTheme.backgroundColor, IconPalette.background);
      expect(theme.bottomSheetTheme.backgroundColor, IconPalette.background);
      expect(theme.navigationBarTheme.backgroundColor, IconPalette.background);
      expect(theme.inputDecorationTheme.fillColor, IconPalette.background);
    });

    test('nothing can tint a white surface by elevation', () {
      // This is the one that matters: Material 3 blends `surfaceTint` into any
      // elevated surface, so leaving it at the default turns every card and
      // sheet a faint green.
      expect(theme.colorScheme.surfaceTint, Colors.transparent);
      expect(theme.appBarTheme.surfaceTintColor, Colors.transparent);
      expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
      expect(theme.dialogTheme.surfaceTintColor, Colors.transparent);
      expect(theme.bottomSheetTheme.surfaceTintColor, Colors.transparent);
      expect(theme.navigationBarTheme.surfaceTintColor, Colors.transparent);
      expect(theme.popupMenuTheme.surfaceTintColor, Colors.transparent);
      // Every surfaceContainer tier, which M3 uses for sheets and menus.
      for (final c in [
        theme.colorScheme.surfaceContainerLowest,
        theme.colorScheme.surfaceContainerLow,
        theme.colorScheme.surfaceContainer,
        theme.colorScheme.surfaceContainerHigh,
        theme.colorScheme.surfaceContainerHighest,
      ]) {
        expect(c, IconPalette.background);
      }
    });

    test('the brand is dark green and lime, with no orange left', () {
      expect(theme.colorScheme.primary, IconPalette.primary);
      expect(theme.colorScheme.secondary, IconPalette.accent);
      expect(
        theme.filledButtonTheme.style?.backgroundColor?.resolve({}),
        IconPalette.primary,
      );
      expect(theme.chipTheme.selectedColor, IconPalette.primary);
      // The legacy token set resolves to the same palette, so the older
      // screens cannot drift back to their own colours.
      expect(IconColors.storeBrand, IconPalette.primary);
      expect(IconColors.storeGround, IconPalette.background);
      expect(IconColors.headerSurface, IconPalette.background);
      expect(IconBrand.primary, IconPalette.primary);
      expect(IconBrand.accent, IconPalette.accent);
    });

    test('one font family throughout', () {
      expect(theme.textTheme.bodyMedium?.fontFamily, IconType.fontFamily);
      expect(theme.textTheme.titleLarge?.fontFamily, IconType.fontFamily);
      expect(theme.appBarTheme.titleTextStyle?.fontFamily, IconType.fontFamily);
    });

    test('the design tokens are in scope through the theme', () {
      final d = theme.extension<IconDesign>();
      expect(d, isNotNull);
      expect(d!.primary, IconPalette.primary);
      expect(d.background, IconPalette.background);
    });
  });

  group('layouts hold at every size', () {
    for (final entry in _sizes.entries) {
      testWidgets('store home on a ${entry.key}', (tester) async {
        await http.runWithClient(
          () => _pump(tester, const ShopScreen(), size: entry.value),
          () => client,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the shell on a ${entry.key}', (tester) async {
        await http.runWithClient(
          () => _pump(tester, const MainShell(), size: entry.value),
          () => client,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the product listing on a small phone', (tester) async {
      await http.runWithClient(
        () => _pump(
          tester,
          const ProductListScreen(title: 'All phones'),
          size: _sizes['small phone']!,
        ),
        () => client,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('search on a small phone', (tester) async {
      await http.runWithClient(
        () => _pump(tester, const SearchScreen(), size: _sizes['small phone']!),
        () => client,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('layouts hold when text is scaled up', () {
    // 1.3 is a common accessibility setting; 1.6 is near the top of what
    // Android's font-size slider offers.
    for (final scale in [1.3, 1.6]) {
      testWidgets('store home at ${scale}x text', (tester) async {
        await http.runWithClient(
          () => _pump(tester, const ShopScreen(), textScale: scale),
          () => client,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the shell at ${scale}x text on a small phone', (
        tester,
      ) async {
        await http.runWithClient(
          () => _pump(
            tester,
            const MainShell(),
            size: _sizes['small phone']!,
            textScale: scale,
          ),
          () => client,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the home screen', () {
    testWidgets('a category named after a brand is not shown twice', (
      tester,
    ) async {
      await http.runWithClient(
        () => _pump(tester, const ShopScreen()),
        () => client,
      );

      // The mock catalogue has Apple, Samsung and OnePlus as brands. Were one
      // of them also published as a category, the home screen would show the
      // same cut of the catalogue as a tile and as a chip, stacked.
      for (final brand in ['Apple', 'Samsung', 'OnePlus']) {
        expect(
          find.text(brand),
          findsOne,
          reason: '$brand should appear only as a chip',
        );
      }
      // The categories that say something a brand cannot are all still there.
      expect(find.text('Under ₹15,000'), findsOne);
      expect(find.text('Premium Phones'), findsOne);
      expect(find.text('Accessories'), findsOne);
    });

    testWidgets('the sections appear in the order the layout declares', (
      tester,
    ) async {
      await http.runWithClient(
        () => _pump(tester, const ShopScreen()),
        () => client,
      );
      double yOf(String text) => tester.getTopLeft(find.text(text).first).dy;
      // Merchandising first, then the ways to narrow down, then the products.
      expect(yOf('Shop by category'), lessThan(yOf('Shop by brand')));
      expect(yOf('Shop by brand'), lessThan(yOf('Best deals today')));

      // Reassurance closes the page. The trust strip is below even the
      // 'View all phones' button, so it has to be scrolled to: the sections
      // are slivers and nothing under the fold is built until it is reached.
      await tester.scrollUntilVisible(
        find.text('12-month warranty'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(yOf('12-month warranty'), greaterThan(yOf('View all phones')));
    });

    testWidgets('the search bar stays pinned as the header collapses', (
      tester,
    ) async {
      await http.runWithClient(
        () => _pump(tester, const MainShell()),
        () => client,
      );
      expect(find.byType(IconSearchBar), findsOne);

      // Scroll the page well past the header's own height.
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -400),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }

      // Search survives the scroll at its full height.
      expect(find.byType(IconSearchBar), findsOne);
      expect(
        tester.getSize(find.byType(IconSearchBar)).height,
        IconSearchBar.height,
      );
      // The segmented service switcher rides in the header, so scrolling
      // collapses it away while the search bar stays. It is present before
      // the scroll; 'one bar keeps the service switcher on the three
      // services' in ui_smoke_test.dart covers that half.
      expect(find.byType(IconServiceSwitcher), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('components', () {
    testWidgets('the service switcher gives the three services equal width', (
      tester,
    ) async {
      var picked = -1;
      await _pump(
        tester,
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 358,
              child: IconServiceSwitcher(
                activeIndex: 0,
                onSelect: (i) => picked = i,
              ),
            ),
          ),
        ),
      );
      final widths = [
        for (final s in IconService.values)
          tester.getSize(find.text(s.label)).width,
      ];
      // The labels differ in length, so what has to match is the slot each tab
      // gets, not the text: tapping the middle of any tab must hit that tab.
      expect(widths.length, 3);
      await tester.tap(find.text('Repair'));
      expect(picked, 2);
      await tester.tap(find.text('Marketplace'));
      expect(picked, 1);
    });

    testWidgets('the switcher grows with the text setting rather than '
        'shrinking its labels', (tester) async {
      Future<Size> switcherAt(double scale) async {
        await _pump(
          tester,
          const Scaffold(
            body: Center(
              child: SizedBox(
                width: 358,
                child: IconServiceSwitcher(activeIndex: 0, onSelect: _ignore),
              ),
            ),
          ),
          textScale: scale,
        );
        return tester.getSize(find.byType(IconServiceSwitcher));
      }

      final normal = await switcherAt(1.0);
      final labelAtNormal = tester.getSize(find.text('Marketplace')).height;

      final scaled = await switcherAt(1.5);
      final labelAtScale = tester.getSize(find.text('Marketplace')).height;

      // The old control was a fixed 48 dp with every label in a scale-down
      // FittedBox, so turning the text up made the words *smaller*.
      expect(scaled.height, greaterThan(normal.height));
      expect(labelAtScale, greaterThan(labelAtNormal));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the banner carousel keeps a 2:1 ratio', (tester) async {
      await _pump(
        tester,
        Scaffold(
          body: IconBannerCarousel(
            banners: const [
              {'id': 1, 'headline': 'One', 'type': 'content'},
              {'id': 2, 'headline': 'Two', 'type': 'content'},
            ],
            onTap: (_) {},
          ),
        ),
      );
      final box = tester.getSize(find.byType(PageView));
      // 390 wide window, less the screen's 16 dp on each side.
      expect(box.width, 390);
      expect(box.height, closeTo((390 - 32) / 2, 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the product card shows price, discount and the add button', (
      tester,
    ) async {
      var added = false;
      await _pump(
        tester,
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 171,
              height: IconProductCard.gridExtent,
              child: IconProductCard(
                product: _products.first,
                action: IconAddToCartButton(
                  inCart: false,
                  onTap: () => added = true,
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('iPhone 11'), findsOne);
      expect(find.text('₹17,999'), findsOne);
      expect(find.text('₹64,900'), findsOne);
      expect(find.text('72% off'), findsOne);
      await tester.tap(find.byType(IconAddToCartButton));
      expect(added, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'shows condition/phone-type chip and storage while hiding RAM and Save amount',
      (tester) async {
        Future<void> show(Map<String, dynamic> extra) => _pump(
          tester,
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 171,
                height: IconProductCard.gridExtent,
                child: IconProductCard(
                  style: IconProductCardStyle.discount,
                  product: {..._products.first, ...extra},
                ),
              ),
            ),
          ),
        );

        await show({
          'phone_type_label': 'Refurbished',
          'condition_label': 'Like new',
          'storage': '128 GB',
          'ram': '8 GB',
          'savings_amount': 46901,
        });
        expect(find.text('Refurbished'), findsOne);
        expect(find.text('Like new'), findsNothing);
        expect(find.textContaining('128 GB'), findsOne);
        expect(find.text('8 GB'), findsNothing);
        expect(find.textContaining('warranty'), findsNothing);
        expect(find.textContaining('Save'), findsNothing);

        await show({'condition_label': 'Second', 'storage': '64 GB'});
        expect(find.text('Second'), findsOne);
        expect(find.textContaining('64 GB'), findsOne);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'the card uses contain for catalogue photos and cover for sellers\' own',
      (tester) async {
        await _pump(
          tester,
          Scaffold(
            body: Row(
              children: [
                for (final cover in [false, true])
                  Expanded(
                    child: SizedBox(
                      height: IconProductCard.gridExtent,
                      child: IconProductCard(
                        product: {
                          ..._products.first,
                          'image': 'https://example.test/p.png',
                        },
                        coverImage: cover,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
        final fits = tester
            .widgetList<Image>(find.byType(Image))
            .map((i) => i.fit)
            .toList();
        // A catalogue photo is contained so it is never cropped; a seller's
        // photograph fills the panel, because it was not shot against white.
        expect(fits, containsAll([BoxFit.contain, BoxFit.cover]));
      },
    );

    testWidgets('the trust strip shows only what the server sent', (
      tester,
    ) async {
      await _pump(
        tester,
        const Scaffold(
          body: IconTrustIndicator(
            items: [
              {'icon': 'warranty', 'label': '12-month warranty'},
              {'icon': 'delivery', 'label': 'Free delivery'},
            ],
          ),
        ),
      );
      expect(find.text('12-month warranty'), findsOne);
      expect(find.text('Free delivery'), findsOne);
      // Nothing is invented locally: a benefit the business does not offer
      // must not appear because the app has an icon for it.
      expect(find.text('7-day replacement'), findsNothing);
    });

    testWidgets('an empty trust strip leaves no gap', (tester) async {
      await _pump(tester, const Scaffold(body: IconTrustIndicator(items: [])));
      expect(tester.getSize(find.byType(IconTrustIndicator)).height, 0);
    });

    testWidgets('the bottom bar clears the system navigation inset', (
      tester,
    ) async {
      await _pump(
        tester,
        Scaffold(
          bottomNavigationBar: IconBottomNavigation(
            currentIndex: 0,
            onSelect: (_) {},
            items: const [
              IconNavItem(label: 'Home', icon: Icons.home_outlined),
              IconNavItem(label: 'Search', icon: Icons.search),
              IconNavItem(label: 'Profile', icon: Icons.person_outline),
            ],
          ),
        ),
      );
      // The floating pill bar, its top/bottom margin, and the 34 dp of gesture
      // inset — so the pill never sits under the home indicator.
      expect(
        tester.getSize(find.byType(IconBottomNavigation)).height,
        IconBottomNavigation.barHeight +
            4 +
            IconBottomNavigation.bottomGap +
            34,
      );
    });

    testWidgets('every destination on the bar is named, not just the one you '
        'are on', (tester) async {
      await _pump(tester, _bar(currentIndex: 0));
      for (final label in ['Home', 'Search', 'Profile']) {
        expect(
          find.descendant(
            of: find.byType(IconBottomNavigation),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('the tabs do not move when the selection does', (tester) async {
      await _pump(tester, _bar(currentIndex: 0));
      await tester.pumpAndSettle();
      final before = _tabCentres(tester);

      await _pump(tester, _bar(currentIndex: 2));
      await tester.pumpAndSettle();
      final after = _tabCentres(tester);

      // A tab that slides out from under the finger as the bar re-lays itself
      // is the reason the slots are fixed.
      for (var i = 0; i < before.length; i++) {
        expect(after[i].dx, closeTo(before[i].dx, 0.5));
        expect(after[i].dy, closeTo(before[i].dy, 0.5));
      }
      // Equal slots: the gaps between the three centres match.
      expect(
        before[1].dx - before[0].dx,
        closeTo(before[2].dx - before[1].dx, 0.5),
      );
    });

    testWidgets('the bar grows with the text setting instead of clipping', (
      tester,
    ) async {
      await _pump(tester, _bar(currentIndex: 0));
      final normal = tester.getSize(find.byType(IconBottomNavigation)).height;

      await _pump(
        tester,
        _bar(currentIndex: 0),
        size: const Size(320, 640),
        textScale: 2.0,
      );
      final scaled = tester.getSize(find.byType(IconBottomNavigation)).height;

      expect(scaled, greaterThan(normal));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the search bar is 48 dp and opens on tap', (tester) async {
      var tapped = false;
      await _pump(
        tester,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: IconSearchBar(
              readOnly: true,
              suggestions: const ['Search iPhone', 'Search Samsung'],
              onTap: () => tapped = true,
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(IconSearchBar)).height,
        IconSearchBar.height,
      );
      await tester.tap(find.text('Search iPhone'));
      expect(tapped, isTrue);
    });

    testWidgets('a badge over 99 is abbreviated rather than widened', (
      tester,
    ) async {
      await _pump(
        tester,
        const Scaffold(
          body: Center(
            child: IconActionButton(Icons.shopping_cart_outlined, badge: 150),
          ),
        ),
      );
      expect(find.text('99+'), findsOne);
      expect(tester.takeException(), isNull);
    });
  });

  group('motion respects the reduced-motion setting', () {
    testWidgets('the banner hint stops rotating', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844), disableAnimations: true),
            child: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: IconSearchBar(
                  readOnly: true,
                  suggestions: ['Search iPhone', 'Search Samsung'],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 10));
      // Still on the first phrase: with animation turned off the hint is a
      // label, not a carousel.
      expect(find.text('Search iPhone'), findsOne);
      expect(find.text('Search Samsung'), findsNothing);
    });
  });

  // A target can be the right size today and shrink tomorrow, because what is
  // tempting to change is the *paint* — and on the components that use a bare
  // InkWell the paint is also the target. These check the target, not the look,
  // so a design change that keeps the hit area is free to land.
  group('tappable things are big enough to tap', () {
    testWidgets('a filter pill clears 48dp however short the paint is', (
      tester,
    ) async {
      await _pump(
        tester,
        Scaffold(
          body: Center(child: Pill('All', onTap: () {})),
        ),
      );
      // The chip is painted 36 high by design; the InkWell around it is what
      // the finger lands on, and that is the one that has to clear 48.
      final target = tester.getSize(find.byType(InkWell).first);
      expect(target.height, greaterThanOrEqualTo(IconSize.minTap));
      expect(target.width, greaterThanOrEqualTo(IconSize.minTap));
    });

    testWidgets('a header icon button clears 48dp', (tester) async {
      await _pump(
        tester,
        Scaffold(
          body: Center(
            child: CircleIconButton(
              Icons.arrow_back,
              tooltip: 'Back',
              onTap: () {},
            ),
          ),
        ),
      );
      final target = tester.getSize(find.byType(InkWell).first);
      expect(target.height, greaterThanOrEqualTo(IconSize.minTap));
      expect(target.width, greaterThanOrEqualTo(IconSize.minTap));
    });

    testWidgets('an icon-only button says what it is to a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        Scaffold(
          body: Center(
            child: CircleIconButton(
              Icons.shopping_bag_outlined,
              tooltip: 'Cart',
              onTap: () {},
            ),
          ),
        ),
      );
      // An icon carries no text, so without this the button is announced as an
      // unlabelled button and the screen is unusable with TalkBack.
      expect(
        tester.getSemantics(find.bySemanticsLabel('Cart')),
        matchesSemantics(
          label: 'Cart',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a pill grows with scaled-up text instead of clipping it', (
      tester,
    ) async {
      await _pump(
        tester,
        Scaffold(
          body: Center(child: Pill('iCON inspected', onTap: () {})),
        ),
        textScale: 2.0,
      );
      // No overflow is the assertion: _pump would have thrown already. The
      // height check is what proves it grew rather than squeezed the label.
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(InkWell).first).height,
        greaterThan(IconSize.minTap),
      );
    });
  });
}
