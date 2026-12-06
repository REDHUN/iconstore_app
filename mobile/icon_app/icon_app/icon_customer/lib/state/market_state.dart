import 'package:flutter/foundation.dart';

import '../core/di/service_locator.dart';
import '../core/location.dart';
import '../repositories/market_repository.dart';

/// Somewhere on the map the marketplace can be centred on: a place the user
/// searched for, a pin they dropped, or their own GPS fix.
@immutable
class MarketPlace {
  final double lat;
  final double lng;

  /// Short name for the header, e.g. "Alappuzha".
  final String name;

  /// Long form for the picker, e.g. "Alappuzha, Kerala, India".
  final String label;

  /// The city the server files ads under, used to keep ads that have no
  /// coordinates yet from vanishing out of the feed.
  final String city;
  final String placeId;

  const MarketPlace({
    required this.lat,
    required this.lng,
    required this.name,
    this.label = '',
    this.city = '',
    this.placeId = '',
  });

  factory MarketPlace.fromJson(Map<String, dynamic> j) => MarketPlace(
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    name: '${j['name'] ?? ''}'.trim().isEmpty
        ? '${j['city'] ?? 'Selected area'}'
        : '${j['name']}',
    label: '${j['label'] ?? ''}',
    city: '${j['city'] ?? ''}',
    placeId: '${j['place_id'] ?? ''}',
  );

  Map<String, dynamic> toJson() => {
    'lat': lat,
    'lng': lng,
    'name': name,
    'label': label,
    'city': city,
    'place_id': placeId,
  };

  @override
  bool operator ==(Object other) =>
      other is MarketPlace &&
      other.lat == lat &&
      other.lng == lng &&
      other.name == name;

  @override
  int get hashCode => Object.hash(lat, lng, name);
}

/// Marketplace-wide state the tabs share: where the buyer is looking and how
/// far around that, which ads are saved, and how many messages are waiting.
class MarketState extends ChangeNotifier {
  final MarketRepository _repo;

  MarketState([MarketRepository? repo])
    : _repo = repo ?? resolve<MarketRepository>();

  /// Distances the picker offers. 25 km covers a city and its suburbs.
  static const radiusChoices = [5.0, 10.0, 25.0, 50.0, 100.0, 250.0];
  static const defaultRadiusKm = 25.0;

  /// null means "All India" — no distance filter at all.
  MarketPlace? place;
  double radiusKm = defaultRadiusKm;
  final Set<int> savedIds = {};
  int unread = 0;

  LocationProblem? locationProblem;
  bool _loaded = false;
  bool _locating = false;

  bool get hasPlace => place != null;
  bool get locating => _locating;
  String get placeLabel => place?.name ?? 'All India';

  String get scopeLabel => place == null
      ? 'Anywhere in India'
      : 'Within ${radiusText(radiusKm)} of ${place!.name}';

  static String radiusText(double km) =>
      km >= 1 ? '${km.round()} km' : '${(km * 1000).round()} m';

  Future<void> init() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final scope = await _repo.loadScope();
      if (scope.radiusKm != null) radiusKm = scope.radiusKm!;
      if (scope.place != null) place = MarketPlace.fromJson(scope.place!);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setPlace(MarketPlace? value, {double? radiusKm}) async {
    final nextRadius = radiusKm ?? this.radiusKm;
    if (place == value && nextRadius == this.radiusKm) return;
    place = value;
    this.radiusKm = nextRadius;
    locationProblem = null;
    notifyListeners();
    await _repo.saveScope(value?.toJson(), nextRadius);
  }

  Future<bool> useCurrentLocation({bool prompt = true}) async {
    if (_locating) return false;
    _locating = true;
    notifyListeners();
    try {
      final fix = await _repo.readCurrentCoordinates(requestPermission: prompt);
      if (!fix.ok) {
        locationProblem = fix.problem;
        return false;
      }
      MarketPlace? found;
      try {
        final data = await _repo.reverseGeocode(fix.lat!, fix.lng!);
        found = MarketPlace.fromJson(data);
      } catch (_) {
        found = MarketPlace(lat: fix.lat!, lng: fix.lng!, name: 'Near you');
      }
      await setPlace(found);
      return true;
    } finally {
      _locating = false;
      notifyListeners();
    }
  }

  Map<String, dynamic> get scopeQuery => place == null
      ? const {}
      : {
          'lat': place!.lat,
          'lng': place!.lng,
          'radius_km': radiusKm,
          if (place!.city.isNotEmpty) 'place_city': place!.city,
        };

  bool isSaved(int id) => savedIds.contains(id);

  void syncSaved(Iterable<dynamic> listings) {
    var changed = false;
    for (final l in listings) {
      if (l is! Map) continue;
      final id = l['id'];
      if (id is! int) continue;
      final saved = l['is_saved'] == true;
      if (saved ? savedIds.add(id) : savedIds.remove(id)) changed = true;
    }
    if (changed) notifyListeners();
  }

  Future<void> toggleSaved(int id) async {
    final want = !savedIds.contains(id);
    want ? savedIds.add(id) : savedIds.remove(id);
    notifyListeners();
    try {
      final confirmed = await _repo.toggleSaved(id, want);
      confirmed ? savedIds.add(id) : savedIds.remove(id);
    } catch (_) {
      want ? savedIds.remove(id) : savedIds.add(id);
    }
    notifyListeners();
  }

  void clear() {
    savedIds.clear();
    unread = 0;
    notifyListeners();
  }

  Future<void> refreshUnread() async {
    if (!_repo.hasAuthToken) {
      if (unread != 0) {
        unread = 0;
        notifyListeners();
      }
      return;
    }
    try {
      final count = await _repo.fetchUnreadCount();
      if (count != unread) {
        unread = count;
        notifyListeners();
      }
    } catch (_) {}
  }

  void setUnread(int count) {
    if (count == unread) return;
    unread = count;
    notifyListeners();
  }
}
