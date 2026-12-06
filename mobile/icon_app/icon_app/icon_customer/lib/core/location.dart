import 'package:geolocator/geolocator.dart';

/// Why the app has no position, so the UI can say something useful instead of
/// a bare failure. Every one of these is survivable: the feed falls back to
/// All India and the user can still pick a place by hand.
enum LocationProblem { denied, deniedForever, serviceOff, failed }

class LocationResult {
  final double? lat;
  final double? lng;
  final LocationProblem? problem;
  const LocationResult({this.lat, this.lng, this.problem});

  bool get ok => lat != null && lng != null;

  String get message => switch (problem) {
    LocationProblem.serviceOff =>
      'Location is turned off on this phone. Turn it on to see phones near you.',
    LocationProblem.denied =>
      'iCON needs location access to show phones near you.',
    LocationProblem.deniedForever =>
      'Location is blocked for iCON. Allow it in Settings to see phones near you.',
    _ => 'We could not work out where you are. Pick your area instead.',
  };
}

/// Thin wrapper over geolocator so the screens never touch the plugin directly
/// and the tests can stay away from platform channels.
class LocationService {
  const LocationService._();

  /// Asks for permission if it has not been asked for yet, then reads the
  /// position. Never throws: every failure comes back as a [LocationProblem].
  static Future<LocationResult> current({bool requestPermission = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult(problem: LocationProblem.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(problem: LocationProblem.deniedForever);
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult(problem: LocationProblem.denied);
      }
      // A city-level feed does not need a rooftop-accurate fix, and asking for one
      // costs the user several seconds of GPS warm-up on a cold start.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LocationResult(lat: position.latitude, lng: position.longitude);
    } catch (_) {
      // A timeout, a platform channel error or a phone with no location hardware
      // all land here, and all mean the same thing to the user.
      final last = await _lastKnown();
      return last ?? const LocationResult(problem: LocationProblem.failed);
    }
  }

  /// Whether permission is already granted, without prompting.
  static Future<bool> hasPermission() async {
    try {
      final permission = await Geolocator.checkPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  static Future<LocationResult?> _lastKnown() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position == null) return null;
      return LocationResult(lat: position.latitude, lng: position.longitude);
    } catch (_) {
      return null;
    }
  }

  static Future<void> openSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {
      // Nothing to recover: the user can still pick a place by hand.
    }
  }
}
