import '../core/location.dart';

/// Injectable service wrapping device GPS permissions and lookups.
class DeviceLocationService {
  Future<LocationResult> current({bool requestPermission = true}) =>
      LocationService.current(requestPermission: requestPermission);

  Future<bool> hasPermission() => LocationService.hasPermission();

  Future<void> openSettings() => LocationService.openSettings();
}
