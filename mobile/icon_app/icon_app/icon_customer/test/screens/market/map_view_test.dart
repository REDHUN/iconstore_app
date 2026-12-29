import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:icon_customer/screens/market/widgets/map_cards.dart';
import 'package:icon_customer/theme/theme.dart';

import '../../support/components.dart';
import '../../support/fake_map.dart';
import '../../support/market.dart';

/// The cards under the map and the pins on it are the same phones, and one of
/// them is chosen in both.
void main() {
  setUpAll(loadAppFonts);

  late FakeMap map;
  setUp(() => map = FakeMap.install());

  /// The pictures of the pins are drawn outside the test's own clock.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  final far = [
    adAt(1, 0, 0, {'title': 'One'}),
    adAt(2, 0.15, 0, {'title': 'Two'}),
    adAt(3, -0.15, 0, {'title': 'Three'}),
  ];

  Future<FakeMarket> open(
    WidgetTester tester,
    List<Map<String, dynamic>> ads, {
    double width = 412,
    double height = 915,
    double textScale = 1,
    bool reducedMotion = false,
  }) async {
    final shop = FakeMarket(ads);
    await pumpMarket(
      tester,
      shop,
      width: width,
      height: height,
      textScale: textScale,
      reducedMotion: reducedMotion,
    );
    await tester.tap(find.bySemanticsLabel('Map'));
    await settle(tester);
    return shop;
  }

  /// The pins lie over the others when they are chosen.
  Marker chosen() => map.markers.singleWhere((m) => m.zIndexInt == 2);
  Marker pinOf(String name) =>
      map.markers.singleWhere((m) => m.infoWindow.title!.contains(name));

  /// The card that stands at the page's margin.
  String cardInFront(WidgetTester tester) {
    for (final card in tester.widgetList<MapCard>(find.byType(MapCard))) {
      final left = tester.getTopLeft(find.byWidget(card)).dx;
      if ((left - AppSpacing.page).abs() < 1) {
        return card.listing['title'] as String;
      }
    }
    return 'none';
  }

  testWidgets('opens on the first phone, in both', (tester) async {
    await open(tester, far);
    expect(map.markers, hasLength(3));
    expect(chosen().infoWindow.title, contains('One'));
    expect(cardInFront(tester), 'One');
    expect(find.text('3 phones in this area'), findsOneWidget);
    expect(map.circles.single.radius, 25000);
  });

  testWidgets('a swipe chooses the pin and moves the map there', (
    tester,
  ) async {
    await open(tester, far);
    await tester.fling(find.byType(MapCards), const Offset(-150, 0), 800);
    await settle(tester);
    expect(cardInFront(tester), 'Two');
    expect(chosen().infoWindow.title, contains('Two'));
    expect(map.camera.value!.target.latitude, closeTo(9.6481, 1e-6));
    expect(find.text('Search this area'), findsNothing);
  });

  testWidgets('a tap on a pin brings its card, the last one too', (
    tester,
  ) async {
    await open(tester, far);
    map.tap(pinOf('Three'));
    await settle(tester);
    expect(cardInFront(tester), 'Three');
    expect(chosen().infoWindow.title, contains('Three'));
    expect(map.camera.value!.target.latitude, closeTo(9.3481, 1e-6));
    expect(find.text('Search this area'), findsNothing);
  });

  testWidgets('each tap on a shared pin goes to its next phone', (
    tester,
  ) async {
    await open(tester, [
      adAt(1, 0, 0, {'title': 'One'}),
      adAt(2, 0, 0, {'title': 'Two'}),
      adAt(3, 0.15, 0, {'title': 'Three'}),
    ]);
    expect(map.markers, hasLength(2));
    for (final next in ['Two', 'One', 'Two']) {
      map.tap(pinOf('2 phones'));
      await settle(tester);
      expect(cardInFront(tester), next);
    }
  });

  testWidgets('a pin of more than five opens up', (tester) async {
    await open(tester, [
      for (var i = 1; i <= 6; i++) adAt(i, i / 1000, 0),
      adAt(7, 0.15, 0),
    ]);
    final before = map.camera.value!.zoom;
    map.tap(pinOf('6 phones'));
    await settle(tester);
    expect(map.camera.value!.zoom, before + AppMarket.pinZoomIn);
    expect(cardInFront(tester), 'Phone 1');
    expect(find.text('Search this area'), findsNothing);
  });

  testWidgets('the pins are grouped again when the zoom has changed', (
    tester,
  ) async {
    await open(tester, far);
    final at = map.camera.value!;
    map.goTo(CameraPosition(target: at.target, zoom: 5), rest: false);
    await settle(tester);
    expect(map.markers, hasLength(3), reason: 'the map still moves');
    map.goTo(CameraPosition(target: at.target, zoom: 5));
    await settle(tester);
    expect(map.markers, hasLength(1));
  });

  testWidgets('only a finger brings "Search this area", and it searches', (
    tester,
  ) async {
    final shop = await open(tester, far);
    await tester.tap(find.bySemanticsLabel('Zoom in'));
    await tester.tap(find.bySemanticsLabel('Show all phones'));
    await settle(tester);
    expect(find.text('Search this area'), findsNothing);

    await tester.dragFrom(const Offset(60, 400), const Offset(0, 90));
    map.goTo(const CameraPosition(target: LatLng(9.7, 76.4), zoom: 11));
    await settle(tester);
    expect(find.text('Search this area'), findsOneWidget);

    await tester.tap(find.text('Search this area'));
    await settle(tester);
    expect(shop.lastAsked['lat'], 9.7);
    expect(shop.lastAsked['lng'], 76.4);
    expect(find.text('Search this area'), findsNothing);
    expect(map.camera.value!.target, const LatLng(9.7, 76.4));
  });

  testWidgets('the shop\'s answer to a filter changes pins and cards', (
    tester,
  ) async {
    final shop = FakeMarket(far);
    final (:page, market: _) = await pumpMarket(tester, shop);
    await tester.tap(find.bySemanticsLabel('Map'));
    await settle(tester);
    shop.ads = [far[2]];
    page.toggleBrand(1);
    await settle(tester);
    expect(find.text('1 phone in this area'), findsOneWidget);
    expect(map.markers, hasLength(1));
    expect(cardInFront(tester), 'Three');
    expect(find.bySemanticsLabel('Filters, 1 on'), findsOneWidget);

    shop.ads = [];
    page.toggleInspected();
    await settle(tester);
    expect(find.text('No phones in this area'), findsOneWidget);
    expect(find.byType(MapCard), findsNothing);
    expect(map.markers, isEmpty);
  });

  testWidgets('coming back from a phone keeps the map and the card', (
    tester,
  ) async {
    final shop = FakeMarket(far);
    final (:page, market: _) = await pumpMarket(tester, shop);
    await tester.tap(find.bySemanticsLabel('Map'));
    await settle(tester);
    map.tap(pinOf('Two'));
    await settle(tester);
    final (camera, moves) = (map.camera.value, map.moves);
    await page.refresh();
    await settle(tester);
    expect(cardInFront(tester), 'Two');
    expect(map.camera.value, camera);
    expect(map.moves, moves);
  });

  testWidgets('says that the phones could not be read, and asks again', (
    tester,
  ) async {
    final shop = FakeMarket(far);
    final (:page, market: _) = await pumpMarket(tester, shop);
    await tester.tap(find.bySemanticsLabel('Map'));
    await settle(tester);
    shop.fails = Exception('no internet');
    await page.load(reset: true);
    await settle(tester);
    expect(find.text('No phones in this area'), findsNothing);
    shop.fails = null;
    await tester.tap(find.text('Could not load phones. Try again'));
    await settle(tester);
    expect(find.text('3 phones in this area'), findsOneWidget);
  });

  testWidgets('with reduced motion the map jumps', (tester) async {
    await open(tester, far, reducedMotion: true);
    map.tap(pinOf('Two'));
    await settle(tester);
    expect(map.moves, greaterThan(0));
    expect(map.jumps, map.moves);
    expect(cardInFront(tester), 'Two');
  });

  for (final (width, height, scale) in [
    (412.0, 915.0, 1.0),
    (360.0, 640.0, 1.0),
    (360.0, 640.0, 2.0),
    (800.0, 1100.0, 1.6),
  ]) {
    testWidgets('nothing lies on Google\'s name at $width x $height, $scale', (
      tester,
    ) async {
      await open(tester, far, width: width, height: height, textScale: scale);
      expectNoOverflow(tester);
      final name = tester.getRect(find.byKey(const Key('google name')));
      expect(
        name.bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(MapCards)).top),
      );
      for (final button in ['Zoom in', 'Zoom out', 'Show all phones']) {
        expect(
          tester.getRect(find.bySemanticsLabel(button)).overlaps(name),
          isFalse,
        );
      }
    });
  }
}
