import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/common.dart';
import 'package:icon_customer/common/widgets/device_picker.dart';
import 'package:icon_customer/core/api.dart';
import 'package:icon_customer/core/di/service_locator.dart';
import 'package:icon_customer/repositories/catalog_repository.dart';
import 'package:icon_customer/screens/repair_landing/widgets/repair_step_page.dart';
import 'package:icon_customer/screens/sell_quote/sell_quote_screen.dart';
import 'package:icon_customer/screens/sell_start/sell_start_screen.dart';
import 'package:icon_customer/screens/sell_variant/sell_variant_screen.dart';
import 'package:icon_customer/screens/shop/models/home_layout_model.dart';
import 'package:icon_customer/state/cart_state.dart';
import 'package:icon_customer/state/store_header.dart';
import 'package:icon_customer/theme/theme.dart';
import 'package:provider/provider.dart';

import '../../support/components.dart';

Map<String, dynamic> _phone(
  int id,
  String name, {
  num? upTo = 67000,
  String series = 'iPhone 16',
}) => {
  'id': id,
  'display_name': name,
  'series': series,
  'image': null,
  'max_buyback_price': ?upTo,
};

class _Catalog implements CatalogRepository {
  Object? error;
  Completer<void>? hold;
  List<String> brands = ['Apple', 'Samsung', 'OnePlus', 'Xiaomi', 'Motorola'];
  List<Map<String, dynamic>> popular = [
    _phone(1, 'Apple iPhone 16 Pro Max', upTo: 118000),
    _phone(2, 'Apple iPhone 16', upTo: 0),
  ];
  List<Map<String, dynamic>> models = [
    _phone(1, 'Apple iPhone 16 Pro Max', upTo: 118000),
    _phone(3, 'Apple iPhone 15', series: 'iPhone 15'),
    _phone(4, 'Apple iPhone 14', series: 'iPhone 14', upTo: null),
  ];
  final asked = <(int?, String)>[];

  @override
  Future<List<dynamic>> fetchBrands(String service) async {
    await hold?.future;
    if (error case final e?) throw e;
    return [
      for (final (i, name) in brands.indexed)
        {'id': i + 1, 'name': name, 'logo': null},
    ];
  }

  @override
  Future<List<dynamic>> fetchPopularSellModels() async => popular;

  @override
  Future<List<dynamic>> fetchModels({
    required String service,
    int? brandId,
    String query = '',
  }) async {
    asked.add((brandId, query));
    if (error case final e?) throw e;
    return models;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(loadAppFonts);

  late _Catalog catalog;

  setUp(() {
    setupDependencies();
    catalog = _Catalog();
    if (sl.isRegistered<CatalogRepository>()) {
      sl.unregister<CatalogRepository>();
    }
    sl.registerSingleton<CatalogRepository>(catalog);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> pump(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(412, 1400),
    double textScale = 1,
    bool reducedMotion = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reducedMotion);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CartState(),
        child: MaterialApp(theme: buildAppTheme(), home: page),
      ),
    );
    await settle(tester);
  }

  Offset at(WidgetTester tester, String label) =>
      tester.getTopLeft(find.bySemanticsLabel(label));

  testWidgets('step 1 has its own title for exchange and for selling', (
    tester,
  ) async {
    await pump(tester, const SellStartScreen(exchangeMode: true));
    expect(find.text('Exchange your phone'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 1 of 4, Brand'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await pump(tester, const SellStartScreen());
    expect(find.text('Sell your phone'), findsOneWidget);
    expect(find.text('How it works'), findsOneWidget);
  });

  testWidgets('a shop without a single exchange price says so', (tester) async {
    catalog
      ..brands = []
      ..popular = [];
    for (final (size, scale) in [
      (const Size(412, 900), 1.0),
      (const Size(360, 640), 1.6),
    ]) {
      await pump(
        tester,
        const SellStartScreen(exchangeMode: true),
        size: size,
        textScale: scale,
      );
      expectNoOverflow(tester);
      expect(find.text('Not available right now'), findsOneWidget);
      expect(find.text('Choose your brand'), findsNothing);
      // No promise of a quote that cannot be given.
      expect(find.text('How it works'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }

    // Prices were added since: "Try again" is enough, no restart.
    await pump(tester, const SellStartScreen(exchangeMode: true));
    catalog.brands = ['Apple'];
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Choose your brand'), findsOneWidget);
    expect(find.text('Apple'), findsOneWidget);
  });

  testWidgets('a popular phone says what it can fetch, never "₹0"', (
    tester,
  ) async {
    await pump(tester, const SellStartScreen());
    expect(find.text('Get up to ₹1,18,000'), findsOneWidget);
    expect(find.text('Apple iPhone 16'), findsOneWidget);
    expect(find.textContaining('Get up to'), findsOneWidget);
    expect(find.bySemanticsLabel('Apple iPhone 16'), findsOneWidget);
  });

  testWidgets('brands are three to a row, and two in large type', (
    tester,
  ) async {
    await pump(tester, const SellStartScreen());
    expect(at(tester, 'OnePlus').dy, at(tester, 'Apple').dy);
    expect(at(tester, 'Xiaomi').dy, greaterThan(at(tester, 'Apple').dy));
    await tester.pumpWidget(const SizedBox());

    await pump(tester, const SellStartScreen(), textScale: 1.6);
    expect(at(tester, 'Samsung').dy, at(tester, 'Apple').dy);
    expect(at(tester, 'OnePlus').dy, greaterThan(at(tester, 'Apple').dy));
  });

  testWidgets('a brand opens its models, a series narrows them, and back '
      'returns to the brands', (tester) async {
    Map<String, dynamic>? picked;
    await pump(
      tester,
      DevicePickerScreen(
        service: 'sell',
        title: 'Sell your phone',
        onModel: (_, model) => picked = model,
      ),
    );
    await tester.tap(find.bySemanticsLabel('Apple'));
    await settle(tester);
    expect(catalog.asked, [(1, '')]);
    expect(find.text('Which Apple phone?'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 2 of 4, Model'), findsOneWidget);
    // One without a price says nothing about a price.
    expect(
      find.textContaining('Get up to', findRichText: true),
      findsNWidgets(2),
    );

    // Under a brand its name is not said again on every phone.
    const phone = 'iPhone 15, get up to \u20b967,000';
    expect(find.text('iPhone 16 Pro Max'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('iPhone 15'));
    await settle(tester);
    expect(find.text('iPhone 16 Pro Max'), findsNothing);
    await tester.tap(find.bySemanticsLabel(phone));
    expect(picked!['id'], 3);

    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.text('Choose your brand'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Apple'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Choose your brand'), findsOneWidget);
  });

  testWidgets('a search needs no brand, and says when it finds nothing', (
    tester,
  ) async {
    catalog.models = [];
    await pump(tester, const SellStartScreen());
    await tester.enterText(find.byType(TextField), 'pixel');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);
    expect(catalog.asked, [(null, 'pixel')]);
    expect(find.textContaining('No models found.'), findsOneWidget);
    // Emptying the field is the way back to the brands.
    await tester.enterText(find.byType(TextField), '');
    await settle(tester);
    expect(find.text('Choose your brand'), findsOneWidget);
  });

  testWidgets('a failure can be tried again, on both steps', (tester) async {
    final offline = ApiException('No connection.', code: 'network');
    catalog.error = offline;
    await pump(tester, const SellStartScreen(), reducedMotion: true);
    expect(find.byType(ErrorView), findsOneWidget);
    catalog.error = null;
    tester.widget<ErrorView>(find.byType(ErrorView)).onRetry();
    await settle(tester);
    expect(find.text('Choose your brand'), findsOneWidget);

    catalog.error = offline;
    await tester.tap(find.bySemanticsLabel('Apple'));
    await settle(tester);
    catalog.error = null;
    tester.widget<ErrorView>(find.byType(ErrorView)).onRetry();
    await settle(tester);
    expect(
      find.bySemanticsLabel('iPhone 15, get up to \u20b967,000'),
      findsOneWidget,
    );
  });

  testWidgets('leaving before the brands arrive is no error', (tester) async {
    catalog.hold = Completer();
    await pump(tester, const SellStartScreen());
    expect(find.text('Choose your brand'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    catalog.hold!.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  group('the top', () {
    const light = AppHeaderModel(
      id: 7,
      style: 'light',
      topColor: '#86ACF0',
      bottomColor: '#F0F5FD',
    );
    const dark = AppHeaderModel(
      id: 9,
      style: 'dark',
      topColor: '#0B3B2E',
      bottomColor: '#14614A',
    );
    tearDown(() => sl<StoreHeader>().value = null);

    Color ink(WidgetTester tester, String words) =>
        tester.widget<Text>(find.text(words)).style!.color!;

    const price = SellQuoteScreen(
      model: {'id': 1, 'display_name': 'Apple iPhone 15'},
      variant: {'id': 1, 'name': '128 GB'},
      quote: {'price': 28500},
      optionIds: [],
    );

    testWidgets('is white on a dark sky and dark on a light one, with the '
        'clock', (tester) async {
      final colors = AppPalette.midnightNavyTangerineLight;
      for (final header in [light, dark]) {
        for (final (page, title) in [
          (const SellStartScreen(), 'Sell your phone'),
          (price, 'Your price'),
        ]) {
          sl<StoreHeader>().value = header;
          await pump(tester, page);
          expect(
            ink(tester, title),
            header == dark ? colors.textOnInverse : isNot(colors.textOnInverse),
          );
          expect(
            SystemChrome.latestStyle?.statusBarIconBrightness,
            header == dark ? Brightness.light : Brightness.dark,
          );
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('draws the steps up to this one, and the rest faint', (
      tester,
    ) async {
      final colors = AppPalette.midnightNavyTangerineLight;
      sl<StoreHeader>().value = dark;
      await pump(tester, const SellVariantScreen(modelId: 3));
      final lines = [
        for (final box in tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(StepBars),
            matching: find.byType(DecoratedBox),
          ),
        ))
          (box.decoration as BoxDecoration).color,
      ];
      final faint = colors.textOnInverse.withValues(
        alpha: AppRepair.barRestDark,
      );
      expect(lines, [colors.textOnInverse, colors.textOnInverse, faint, faint]);
    });
  });

  testWidgets('holds long names, large type and a narrow phone', (
    tester,
  ) async {
    const long = 'Samsung Galaxy Z Fold6 Ultra Special Edition Enterprise';
    catalog
      ..popular = [_phone(1, long), _phone(2, long, upTo: 0)]
      ..models = [
        _phone(1, long),
        _phone(2, 'Apple iPhone 15', series: 'A very long series name'),
      ];
    for (final width in [360.0, 412.0]) {
      for (final scale in [1.0, 1.6]) {
        await pump(
          tester,
          const SellStartScreen(exchangeMode: true),
          size: Size(width, 740),
          textScale: scale,
          reducedMotion: true,
        );
        expectNoOverflow(tester);
        await tester.dragUntilVisible(
          find.bySemanticsLabel('Samsung'),
          find.byType(CustomScrollView).last,
          const Offset(0, -80),
        );
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('Samsung'));
        await settle(tester);
        expect(find.text('Which Samsung phone?'), findsOneWidget);
        expectNoOverflow(tester);
        await tester.pumpWidget(const SizedBox());

        await pump(
          tester,
          SellQuoteScreen(
            model: _phone(1, long),
            variant: const {'id': 1, 'name': '12 GB / 1 TB'},
            quote: const {'price': 118000},
            optionIds: const [],
            exchangeMode: true,
          ),
          size: Size(width, 740),
          textScale: scale,
          reducedMotion: true,
        );
        expect(find.bySemanticsLabel('Step 4 of 4, Get paid'), findsOneWidget);
        expectNoOverflow(tester);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
