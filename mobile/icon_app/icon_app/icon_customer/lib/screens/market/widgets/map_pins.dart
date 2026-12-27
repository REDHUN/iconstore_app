import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/format.dart';
import '../../../theme/theme.dart';

/// One ad that can be put on the map.
@immutable
class MapPhone {
  final Map<String, dynamic> ad;
  final int id;
  final LatLng at;

  const MapPhone._(this.ad, this.id, this.at);

  /// Null for an ad that does not say where it is.
  static MapPhone? of(Object? raw) {
    if (raw is! Map) return null;
    final ad = Map<String, dynamic>.from(raw);
    final (id, lat, lng) = (ad['id'], ad['lat'], ad['lng']);
    if (id is! int || lat is! num || lng is! num) return null;
    return MapPhone._(ad, id, LatLng(lat.toDouble(), lng.toDouble()));
  }

  String get url => '${ad['image'] ?? ''}'.trim();
  bool get inspected => ad['is_inspected'] == true;
  num? get distance =>
      ad['distance_km'] is num ? ad['distance_km'] as num : null;

  /// "₹29k", "₹31.5k", "₹1.2L".
  String get shortPrice {
    final price = ad['price'];
    if (price is! num) return '₹—';
    String short(double value, String unit) =>
        '₹${value.toStringAsFixed(1).replaceFirst('.0', '')}$unit';
    if (price >= 100000) return short(price / 100000, 'L');
    if (price >= 1000) return short(price / 1000, 'k');
    return '₹${price.toInt()}';
  }

  /// What a screen reader says for its pin.
  String get name => '${ad['title']}, ${inr(ad['price'] as num?)}';
}

/// The phones of the list that are on the map, in the order of the cards under
/// it: nearest first when the buyer has chosen a place, and as in the list when
/// not.
List<MapPhone> mapPhones(
  Iterable<dynamic> items, {
  required bool nearestFirst,
}) {
  final phones = [for (final raw in items) ?MapPhone.of(raw)];
  if (!nearestFirst) return phones;
  final place = {for (final (i, p) in phones.indexed) p.id: i};
  return phones..sort((a, b) {
    final (da, db) = (a.distance, b.distance);
    final far = da == null || db == null
        ? (da == null ? 1 : 0) - (db == null ? 1 : 0)
        : da.compareTo(db);
    // The same distance: as in the list.
    return far != 0 ? far : place[a.id]!.compareTo(place[b.id]!);
  });
}

/// One pin, for one phone or for a few that are too close to stand apart.
@immutable
class MapPin {
  final List<MapPhone> phones;
  final LatLng at;

  const MapPin(this.phones, this.at);

  bool get group => phones.length > 1;
  bool get inspected => phones.any((p) => p.inspected);
  bool holds(int? id) => phones.any((p) => p.id == id);

  String get label =>
      group ? '${phones.length} phones' : phones.first.shortPrice;

  /// What a screen reader says for it.
  String get name => group
      ? [label, for (final p in phones.take(_named)) p.name].join('. ')
      : phones.first.name;

  /// A pin of a hundred phones does not have to be read to the end.
  static const _named = 5;

  /// The same pin at another zoom has the same name, so the map moves it and does
  /// not take it away and put it back.
  String get key => phones.map((p) => p.id).join('_');

  /// Whether all of them are at one spot, where going nearer parts nothing.
  bool get oneSpot => phones.every(
    (p) =>
        (p.at.latitude - at.latitude).abs() < 1e-5 &&
        (p.at.longitude - at.longitude).abs() < 1e-5,
  );

  /// The phone a tap goes to: the first, or the one after the chosen one.
  MapPhone next(int? chosen) {
    final i = phones.indexWhere((p) => p.id == chosen);
    return phones[(i + 1) % phones.length];
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Puts [phones] on as few pins as it takes for no pin to lie on another.
///
/// [sizeOf] is how large a pin with some words on it is on the screen; it stands
/// over its place with its point on it. Two that touch become one, in the middle
/// of their phones, and because that one may touch a third it goes on until
/// nothing touches.
/// ─────────────────────────────────────────────────────────────────────────────
List<MapPin> groupPins(
  List<MapPhone> phones, {
  required double zoom,
  required Size Function(MapPin pin) sizeOf,

  /// How far the map is turned, in degrees. The pins stay upright on it.
  double bearing = 0,
}) {
  final world = _worldAt(zoom);
  final heaps = [
    for (final p in phones)
      _Heap([p], _turn(_onScreen(p.at, world), -bearing), sizeOf),
  ];

  var touched = true;
  while (touched) {
    touched = false;
    for (var i = 0; i < heaps.length; i++) {
      for (var j = i + 1; j < heaps.length; j++) {
        if (!heaps[i].touches(heaps[j])) continue;
        heaps[i] = heaps[i].and(heaps[j]);
        heaps.removeAt(j);
        touched = true;
        // The larger one may touch those already passed.
        j = i;
      }
    }
  }

  final order = {for (final (i, p) in phones.indexed) p.id: i};
  return [
    for (final heap in heaps)
      heap.phones.length == 1
          ? MapPin(heap.phones, heap.phones.first.at)
          : MapPin(
              [...heap.phones]
                ..sort((a, b) => order[a.id]!.compareTo(order[b.id]!)),
              heap.oneSpot ?? _onEarth(_turn(heap.at, bearing), world),
            ),
  ];
}

class _Heap {
  final List<MapPhone> phones;
  final Offset at;
  final Size Function(MapPin pin) sizeOf;
  final Size size;

  _Heap(this.phones, this.at, this.sizeOf)
    : size = sizeOf(MapPin(phones, phones.first.at));

  /// Their place, when it is the same for all: working it back from the screen
  /// would move it by a hair each time.
  LatLng? get oneSpot =>
      phones.every((p) => p.at == phones.first.at) ? phones.first.at : null;

  bool touches(_Heap other) =>
      (at.dx - other.at.dx).abs() <
          (size.width + other.size.width) / 2 + AppMarket.pinRoom &&
      (at.dy - other.at.dy).abs() <
          math.max(size.height, other.size.height) + AppMarket.pinRoom;

  _Heap and(_Heap other) {
    final (a, b) = (phones.length, other.phones.length);
    return _Heap(
      [...phones, ...other.phones],
      (at * a.toDouble() + other.at * b.toDouble()) / (a + b).toDouble(),
      sizeOf,
    );
  }
}

/// Google's map is this wide at zoom 0, in logical pixels, and twice as wide at
/// each zoom after it.
const _tile = 256.0;

double _worldAt(double zoom) => _tile * math.pow(2, zoom);

Offset _turn(Offset at, double degrees) {
  if (degrees == 0) return at;
  final a = degrees * math.pi / 180;
  final (sin, cos) = (math.sin(a), math.cos(a));
  return Offset(at.dx * cos - at.dy * sin, at.dx * sin + at.dy * cos);
}

/// Where [at] is on the screen, from the middle of a map that shows [middle].
Offset placeOnMap(
  LatLng at, {
  required LatLng middle,
  required double zoom,
  double bearing = 0,
}) {
  final world = _worldAt(zoom);
  return _turn(_onScreen(at, world) - _onScreen(middle, world), -bearing);
}

Offset _onScreen(LatLng at, num world) {
  final sin = math.sin(at.latitude * math.pi / 180).clamp(-0.9999, 0.9999);
  return Offset(
    (at.longitude / 360 + 0.5) * world,
    (0.5 - math.log((1 + sin) / (1 - sin)) / (4 * math.pi)) * world,
  );
}

LatLng _onEarth(Offset at, num world) {
  final n = math.pi * (1 - 2 * at.dy / world);
  return LatLng(
    math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi,
    (at.dx / world - 0.5) * 360,
  );
}

double _zoomed(double times) => math.log(times) / math.ln2;

/// The zoom at which a circle of [radiusKm] round [at] is [room] wide.
double zoomFor(LatLng at, {required double radiusKm, required double room}) {
  const metres = 156543.03;
  final wide = metres * math.cos(at.latitude * math.pi / 180) * room;
  return _zoomed(
    wide / (radiusKm * 2000),
  ).clamp(AppMarket.mapLeastZoom, AppMarket.mapMostZoom);
}

/// Where the map has to stand so that all of [phones] are seen with their pins,
/// [pin] high, in a map that is [room] large.
///
/// Worked out here because the map's own way of doing it fails when what is kept
/// free at the sides is more than a small phone has.
CameraPosition fitPhones(
  List<MapPhone> phones, {
  required Size room,
  required double pin,
}) {
  final at = [for (final p in phones) _onScreen(p.at, _tile)];
  final left = at.map((p) => p.dx).reduce(math.min);
  final right = at.map((p) => p.dx).reduce(math.max);
  final top = at.map((p) => p.dy).reduce(math.min);
  final bottom = at.map((p) => p.dy).reduce(math.max);

  final wide = math.max(room.width - AppMarket.mapFit.width, 1.0);
  final high = math.max(room.height - AppMarket.mapFit.height - pin, 1.0);
  final spread = math.max((right - left) / wide, (bottom - top) / high);
  // Nearly at one spot: there is nothing to fit, only a town to show.
  final zoom = spread < 1e-6
      ? AppMarket.mapOneZoom
      : _zoomed(1 / spread).clamp(AppMarket.mapLeastZoom, AppMarket.mapFitZoom);
  // A pin stands over its place, so the middle is a little higher.
  final up = pin / 2 / math.pow(2, zoom);
  return CameraPosition(
    target: _onEarth(
      Offset((left + right) / 2, (top + bottom) / 2 - up),
      _tile,
    ),
    zoom: zoom,
  );
}
