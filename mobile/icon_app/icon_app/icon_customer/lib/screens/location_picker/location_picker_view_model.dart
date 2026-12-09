import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/market_repository.dart';
import '../../state/market_state.dart';

/// Manages place search suggestions, reverse geocoding, GPS lookups, and radius state.
class LocationPickerViewModel extends ChangeNotifier {
  static const LatLng _fallbackCentre = LatLng(20.5937, 78.9629);

  final MarketRepository _repository;
  final bool withRadius;

  final TextEditingController searchController = TextEditingController();
  final FocusNode searchFocus = FocusNode();
  late final ValueNotifier<CameraPosition> camera;
  final ValueNotifier<bool> moving = ValueNotifier<bool>(false);
  late final CameraPosition startPosition;

  Timer? _debounce;
  MarketPlace? _picked;
  double _radiusKm;
  List<dynamic> _suggestions = const [];
  bool _searching = false;
  bool _resolving = false;
  String? _error;
  bool _disposed = false;

  VoidCallback? onRequestCameraMove;

  LocationPickerViewModel({
    MarketPlace? initial,
    double initialRadiusKm = MarketState.defaultRadiusKm,
    this.withRadius = true,
    MarketRepository? repository,
  }) : _picked = initial,
       _radiusKm = initialRadiusKm,
       _repository = repository ?? resolve<MarketRepository>() {
    startPosition = CameraPosition(
      target: centre,
      zoom: _picked == null ? 4.2 : 10.2,
    );
    camera = ValueNotifier(startPosition);
    if (_picked == null) {
      useCurrentLocation(prompt: false, quiet: true);
    }
  }

  MarketPlace? get picked => _picked;
  double get radiusKm => _radiusKm;
  List<dynamic> get suggestions => _suggestions;
  bool get searching => _searching;
  bool get resolving => _resolving;
  String? get error => _error;
  LatLng get centre =>
      _picked == null ? _fallbackCentre : LatLng(_picked!.lat, _picked!.lng);
  bool get showingSuggestions =>
      _suggestions.isNotEmpty ||
      _searching ||
      searchController.text.trim().length >= 2;

  void onQueryChanged(String value) {
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      _suggestions = const [];
      _searching = false;
      notifyListeners();
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _fetchSuggestions(q),
    );
  }

  void clearSearch() {
    searchController.clear();
    onQueryChanged('');
  }

  Future<void> _fetchSuggestions(String query) async {
    _searching = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.searchPlaces(
        query,
        lat: _picked?.lat,
        lng: _picked?.lng,
      );
      if (_disposed || searchController.text.trim() != query) return;
      _suggestions = data;
    } catch (e) {
      if (_disposed) return;
      _error = '$e';
    } finally {
      if (!_disposed) {
        _searching = false;
        notifyListeners();
      }
    }
  }

  Future<void> choosePlace(String placeId) async {
    searchFocus.unfocus();
    _resolving = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.fetchPlaceDetails(placeId);
      if (_disposed) return;
      _picked = MarketPlace.fromJson(data);
      _suggestions = const [];
      searchController.clear();
      onRequestCameraMove?.call();
    } catch (e) {
      if (_disposed) return;
      _error = '$e';
    } finally {
      if (!_disposed) {
        _resolving = false;
        notifyListeners();
      }
    }
  }

  Future<void> nameSpot(LatLng target) async {
    _resolving = true;
    _picked = MarketPlace(
      lat: target.latitude,
      lng: target.longitude,
      name: 'Selected location',
    );
    notifyListeners();
    try {
      final named = await _repository.reverseGeocode(
        target.latitude,
        target.longitude,
      );
      if (_disposed) return;
      _picked = MarketPlace.fromJson(named);
    } catch (_) {
      // Keep the picked coordinates even when reverse geocoding fails.
    } finally {
      if (!_disposed) {
        _resolving = false;
        notifyListeners();
      }
    }
  }

  Future<void> useCurrentLocation({
    bool prompt = true,
    bool quiet = false,
  }) async {
    _resolving = true;
    if (!quiet) _error = null;
    notifyListeners();
    try {
      final fix = await _repository.readCurrentCoordinates(
        requestPermission: prompt,
      );
      if (_disposed) return;
      if (!fix.ok) {
        if (!quiet) _error = fix.message;
        return;
      }
      var place = MarketPlace(lat: fix.lat!, lng: fix.lng!, name: 'Near you');
      try {
        final data = await _repository.reverseGeocode(fix.lat!, fix.lng!);
        place = MarketPlace.fromJson(data);
      } catch (_) {
        // Coordinates are sufficient fallback.
      }
      if (_disposed) return;
      _picked = place;
      if (prompt) {
        searchFocus.unfocus();
        _suggestions = const [];
        searchController.clear();
      }
      onRequestCameraMove?.call();
    } finally {
      if (!_disposed) {
        _resolving = false;
        notifyListeners();
      }
    }
  }

  void setRadius(double radiusKm) {
    if (_radiusKm == radiusKm) return;
    _radiusKm = radiusKm;
    notifyListeners();
    onRequestCameraMove?.call();
  }

  Future<void> openSettings() => _repository.openLocationSettings();

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    searchController.dispose();
    searchFocus.dispose();
    camera.dispose();
    moving.dispose();
    super.dispose();
  }
}
