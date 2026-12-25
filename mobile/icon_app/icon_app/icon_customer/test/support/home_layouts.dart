import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/shop_repository.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/screens/shop/shop_screen.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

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

class _FixedHome implements ShopRepository {
  final List<Map<String, dynamic>> sections;
  _FixedHome(this.sections);

  @override
  Future<HomeLayoutResponse?> getCachedDynamicHome() async => null;

  @override
  Future<HomeLayoutResponse> fetchDynamicHome({
    String? platform,
    String? appVersion,
    String layoutKey = 'store_home',
  }) async => HomeLayoutResponse.fromJson({
    'layout_key': layoutKey,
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
  double textScale = 1,
  bool reducedMotion = false,
  int bagCount = 0,
  ValueChanged<int>? onSelectSection,
}) async {
  setupDependencies();
  sl.unregister<ShopRepository>();
  sl.registerSingleton<ShopRepository>(_FixedHome(sections));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 915);
  tester.view.padding = const FakeViewPadding(top: 36);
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
