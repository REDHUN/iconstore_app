import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/core/theme.dart';
import 'package:icon_customer/screens/location_picker/location_picker_screen.dart';
import 'package:icon_customer/common/widgets/marketplace_widgets.dart';
import 'package:icon_customer/state/market_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _alappuzha = MarketPlace(
  lat: 9.4981,
  lng: 76.3388,
  name: 'Alappuzha',
  label: 'Alappuzha, Kerala, India',
  city: 'Alappuzha',
  placeId: 'ChIJtest',
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  MarketState? market,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider<MarketState>.value(
      value: market ?? MarketState(),
      child: MaterialApp(
        theme: buildTheme(),
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('distanceText', () {
    test('reads as metres under a kilometre', () {
      expect(distanceText(0.3), ' · 300 m');
      expect(distanceText(0.95), ' · 950 m');
    });

    test('keeps one decimal while it is useful, then drops it', () {
      expect(distanceText(3.24), ' · 3.2 km');
      expect(distanceText(9.9), ' · 9.9 km');
      expect(distanceText(24.6), ' · 25 km');
    });

    test('is absent when the feed is not centred anywhere', () {
      expect(distanceText(null), isNull);
      expect(distanceText('far'), isNull);
    });
  });

  group('MarketState scope', () {
    test('starts on All India and sends no coordinates', () {
      final market = MarketState();
      expect(market.hasPlace, isFalse);
      expect(market.placeLabel, 'All India');
      expect(market.scopeQuery, isEmpty);
      expect(market.scopeLabel, 'Anywhere in India');
    });

    test('a picked place becomes the browse query', () async {
      final market = MarketState();
      await market.setPlace(_alappuzha, radiusKm: 10);
      expect(market.hasPlace, isTrue);
      expect(market.placeLabel, 'Alappuzha');
      expect(market.scopeLabel, 'Within 10 km of Alappuzha');
      expect(market.scopeQuery, {
        'lat': 9.4981,
        'lng': 76.3388,
        'radius_km': 10.0,
        'place_city': 'Alappuzha',
      });
    });

    test('the chosen area survives a restart', () async {
      final saved = MarketState();
      await saved.setPlace(_alappuzha, radiusKm: 50);

      final restored = MarketState();
      await restored.init();
      expect(restored.place, _alappuzha);
      expect(restored.radiusKm, 50);
    });

    test('clearing the place drops the distance filter', () async {
      final market = MarketState();
      await market.setPlace(_alappuzha);
      await market.setPlace(null);
      expect(market.scopeQuery, isEmpty);
      expect(market.placeLabel, 'All India');
    });

    test('radius reads in whole kilometres', () {
      expect(MarketState.radiusText(5), '5 km');
      expect(MarketState.radiusText(250), '250 km');
    });
  });

  group('the fixed radius ring', () {
    // The ring is drawn in screen pixels over the map's centre, so these sums
    // are what keep it honest about the kilometres it claims.
    test('one pixel covers the whole equator at zoom 0', () {
      expect(mapMetresPerPixel(0, 0), closeTo(156543.03, 0.01));
    });

    test('each zoom level halves what a pixel covers', () {
      expect(
        mapMetresPerPixel(0, 1),
        closeTo(mapMetresPerPixel(0, 0) / 2, 0.01),
      );
      expect(mapMetresPerPixel(0, 10), closeTo(152.87, 0.01));
    });

    test('a pixel covers less ground away from the equator', () {
      // Mercator: 60°N is exactly half.
      expect(
        mapMetresPerPixel(60, 10),
        closeTo(mapMetresPerPixel(0, 10) / 2, 0.01),
      );
      // Kerala, where the app is used, is close to the equator.
      expect(mapMetresPerPixel(9.5, 10), closeTo(150.78, 0.05));
    });

    test(
      'the fitted zoom sizes the ring to the map, not the other way round',
      () {
        // 390x520 is roughly the map area on a phone, once the search box and
        // the footer have taken their share.
        for (final km in MarketState.radiusChoices) {
          final zoom = mapFitZoom(
            radiusKm: km,
            lat: 9.5,
            viewportShortSide: 390,
          );
          final diameter = 2 * km * 1000 / mapMetresPerPixel(9.5, zoom);
          expect(
            diameter,
            closeTo(390 * mapRingFraction, 1),
            reason: '$km km should fill the same share of the screen',
          );
        }
      },
    );

    test('the ring leaves room for the towns around it', () {
      expect(mapRingFraction, lessThan(0.5));
      final zoom = mapFitZoom(radiusKm: 25, lat: 9.5, viewportShortSide: 390);
      final diameter = 2 * 25 * 1000 / mapMetresPerPixel(9.5, zoom);
      expect(diameter, lessThan(390), reason: 'must not touch the edges');
    });

    test('the country-wide opening view cannot show a ring on its own', () {
      // With nothing picked yet the picker starts on the centre of India at
      // zoom 4.2. At that zoom the default ring is a handful of pixels across
      // and sits behind the 42 px pin, so it reads as no radius at all.
      const indiaLat = 20.5937;
      final unfitted =
          2 *
          MarketState.defaultRadiusKm *
          1000 /
          mapMetresPerPixel(indiaLat, 4.2);
      expect(
        unfitted,
        lessThan(10),
        reason: 'the opening zoom alone leaves the ring invisible',
      );

      // Which is why the picker fits the camera as soon as the map exists,
      // rather than only once a place has been picked.
      final zoom = mapFitZoom(
        radiusKm: MarketState.defaultRadiusKm,
        lat: indiaLat,
        viewportShortSide: 390,
      );
      final fitted =
          2 *
          MarketState.defaultRadiusKm *
          1000 /
          mapMetresPerPixel(indiaLat, zoom);
      expect(fitted, closeTo(390 * mapRingFraction, 1));
    });

    test('a bigger radius means a wider view, never a bigger ring', () {
      double zoom(double km) =>
          mapFitZoom(radiusKm: km, lat: 9.5, viewportShortSide: 390);
      expect(zoom(50), lessThan(zoom(25)));
      expect(zoom(250), lessThan(zoom(100)));
    });

    test('the zoom stays inside what the map can actually show', () {
      expect(
        mapFitZoom(radiusKm: 0.01, lat: 9.5, viewportShortSide: 390),
        lessThanOrEqualTo(16.0),
      );
      expect(
        mapFitZoom(radiusKm: 20000, lat: 9.5, viewportShortSide: 390),
        greaterThanOrEqualTo(2.5),
      );
    });

    test('zooming in grows the ring, not the area it stands for', () {
      double diameter(double zoom) =>
          2 * 25 * 1000 / mapMetresPerPixel(9.5, zoom);
      expect(diameter(11), closeTo(diameter(10) * 2, 0.5));
    });
  });

  group('LocationField', () {
    testWidgets('prompts when nothing is picked', (tester) async {
      await _pump(tester, LocationField(onTap: () {}));
      expect(find.text('Pick where the phone is'), findsOneWidget);
    });

    testWidgets('shows the picked place and its full address', (tester) async {
      await _pump(tester, LocationField(value: _alappuzha, onTap: () {}));
      expect(find.text('Alappuzha'), findsOneWidget);
      expect(find.text('Alappuzha, Kerala, India'), findsOneWidget);
    });

    testWidgets('surfaces the error the form sets', (tester) async {
      await _pump(
        tester,
        LocationField(errorText: 'Pick where the phone is', onTap: () {}),
      );
      expect(
        find.text('Pick where the phone is'),
        findsNWidgets(2),
      ); // placeholder + error
    });

    testWidgets('opens the picker when tapped', (tester) async {
      var tapped = false;
      await _pump(tester, LocationField(onTap: () => tapped = true));
      // The field's Column fills the body, so tap the row itself, not its centre.
      await tester.tap(find.text('Pick where the phone is'));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });

  group('ListingCard', () {
    final listing = {
      'id': 7,
      'title': 'iPhone 13, 128 GB',
      'price': 32500,
      'condition_label': 'Like new',
      'city': 'Alappuzha',
      'image': null,
      'image_count': 1,
      'state': 'active',
      'published_at': '2026-12-03 10:00:00',
      'is_mine': false,
      'is_inspected': false,
      'is_saved': false,
    };

    testWidgets('shows how far away the phone is', (tester) async {
      await _pump(
        tester,
        ListingCard(listing: {...listing, 'distance_km': 3.2}),
      );
      expect(find.textContaining('Alappuzha · 3.2 km'), findsOneWidget);
    });

    testWidgets('shows only the city when there is no distance', (
      tester,
    ) async {
      await _pump(
        tester,
        ListingCard(listing: {...listing, 'distance_km': null}),
      );
      // No distance means no separator either: the line is the city alone,
      // not 'Alappuzha ·' with nothing after it.
      expect(find.text('Alappuzha'), findsOneWidget);
      expect(find.textContaining('km'), findsNothing);
    });

    testWidgets('a very close seller reads as Nearby, not "0 m"', (
      tester,
    ) async {
      await _pump(
        tester,
        ListingCard(listing: {...listing, 'distance_km': 0.0}),
      );
      expect(find.textContaining('Nearby'), findsOneWidget);
      expect(find.textContaining('0 m'), findsNothing);
    });

    testWidgets('a long place name cuts the line, it does not break the row', (
      tester,
    ) async {
      await _pump(
        tester,
        ListingCard(
          listing: {
            ...listing,
            'city': 'Thiruvananthapuram Corporation Area',
            'distance_km': 0.0,
          },
        ),
      );
      // Place, distance and age are one ellipsising line on purpose. Splitting
      // them so the age always survived overflowed the row on a narrow grid
      // card, which is the worse failure: an ellipsis is a reading problem,
      // a RenderFlex overflow is a broken screen.
      expect(find.textContaining('Thiruvananthapuram'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
