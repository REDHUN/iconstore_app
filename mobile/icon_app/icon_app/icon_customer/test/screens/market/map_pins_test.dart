import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/screens/market/widgets/map_pins.dart';
import 'package:icon_customer/theme/theme.dart';

import '../../support/market.dart';

/// Which phones share a pin.
void main() {
  const pin = Size(110, 57);
  Size sizeOf(MapPin p) => p.group ? const Size(160, 57) : pin;

  List<MapPhone> phones(List<Map<String, dynamic>> ads, {bool near = false}) =>
      mapPhones(ads, nearestFirst: near);
  List<List<int>> ids(List<MapPin> pins) => [
    for (final p in pins) [for (final phone in p.phones) phone.id],
  ];

  final town = phones([
    adAt(1, 0, 0),
    adAt(2, 0.004, 0.004),
    adAt(3, 0.12, 0.01),
    adAt(4, 0.121, 0.012),
    adAt(5, -0.08, 0.03),
  ]);

  test('an ad without a place has no pin', () {
    expect(phones([ad(1), adAt(2, 0, 0)]).map((p) => p.id), [2]);
  });

  test('phones close together share one, and part when nearer', () {
    expect(ids(groupPins(town, zoom: 11, sizeOf: sizeOf)), [
      [1, 2],
      [3, 4],
      [5],
    ]);
    expect(groupPins(town, zoom: 17, sizeOf: sizeOf), hasLength(5));
    expect(groupPins(town, zoom: 4, sizeOf: sizeOf), hasLength(1));
  });

  test('no pin lies on another, at any zoom and however the map is turned', () {
    // Forty phones scattered over and round a town, always the same ones.
    final many = phones([
      for (var i = 0; i < 40; i++)
        adAt(i, (i * 37 % 41 - 20) / 150, (i * 53 % 43 - 21) / 150),
    ]);
    for (var zoom = 5.0; zoom <= 18; zoom += 0.5) {
      for (final bearing in [0.0, 35.0, 200.0]) {
        final pins = groupPins(
          many,
          zoom: zoom,
          bearing: bearing,
          sizeOf: sizeOf,
        );
        expect(
          pins.expand((p) => p.phones).map((p) => p.id).toSet(),
          hasLength(40),
        );
        final boxes = [
          for (final p in pins)
            Alignment.bottomCenter.inscribe(
              sizeOf(p),
              Rect.fromCenter(
                center: placeOnMap(
                  p.at,
                  middle: many.first.at,
                  zoom: zoom,
                  bearing: bearing,
                ),
                width: 0,
                height: 0,
              ),
            ),
        ];
        for (var i = 0; i < boxes.length; i++) {
          for (var j = i + 1; j < boxes.length; j++) {
            expect(boxes[i].overlaps(boxes[j]), isFalse, reason: 'zoom $zoom');
          }
        }
      }
    }
  });

  test('phones at the very same spot stay together however near', () {
    final pins = groupPins(
      phones([adAt(1, 0, 0), adAt(2, 0, 0)]),
      zoom: 20,
      sizeOf: sizeOf,
    );
    expect(pins.single.oneSpot, isTrue);
    expect(pins.single.label, '2 phones');
    expect(pins.single.at, town.first.at);
  });

  test('tapping goes round the phones of a pin', () {
    final group = groupPins(town, zoom: 4, sizeOf: sizeOf).single;
    final seen = <int>[];
    int? chosen;
    for (var i = 0; i < 6; i++) {
      seen.add(chosen = group.next(chosen).id);
    }
    expect(seen, [1, 2, 3, 4, 5, 1]);
  });

  test('nearest first only with a place, and unknown distances last', () {
    final ads = [
      adAt(1, 0, 0, {'distance_km': 9.0}),
      adAt(2, 0, 0),
      adAt(3, 0, 0, {'distance_km': 2}),
      adAt(4, 0, 0, {'distance_km': 9.0}),
    ];
    expect(phones(ads, near: true).map((p) => p.id), [3, 1, 4, 2]);
    expect(phones(ads).map((p) => p.id), [1, 2, 3, 4]);
  });

  test('the price on a pin is short', () {
    String short(Object? price) =>
        MapPhone.of(adAt(1, 0, 0, {'price': price}))!.shortPrice;
    expect(short(29000), '₹29k');
    expect(short(31500), '₹31.5k');
    expect(short(120000), '₹1.2L');
    expect(short(200000), '₹2L');
    expect(short(850), '₹850');
    expect(short(null), '₹—');
  });

  test('all phones are in sight when all are shown', () {
    for (final room in [const Size(412, 520), const Size(320, 140)]) {
      final camera = fitPhones(town, room: room, pin: pin.height);
      for (final p in town) {
        final at = placeOnMap(p.at, middle: camera.target, zoom: camera.zoom);
        expect(at.dx.abs(), lessThan(room.width / 2));
        expect(at.dy, lessThan(room.height / 2));
        expect(at.dy - pin.height, greaterThan(-room.height / 2));
      }
    }
    final one = fitPhones([town.first], room: const Size(412, 520), pin: 57);
    expect(one.zoom, AppMarket.mapOneZoom);
  });
}
