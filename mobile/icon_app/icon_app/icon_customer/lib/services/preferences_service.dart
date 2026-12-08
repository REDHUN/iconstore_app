import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_prefs.dart';

/// Injectable persistence service for local user preferences, session metadata,
/// recently viewed products, recent searches and marketplace scope.
class PreferencesService {
  static const _kRole = 'icon_role';
  static const _kPlace = 'icon_market_place';
  static const _kRadius = 'icon_market_radius_km';

  Future<bool> onboardingComplete() => AppPrefs.onboardingComplete();
  Future<void> setOnboardingComplete() => AppPrefs.setOnboardingComplete();

  Future<int> activeService() => AppPrefs.activeService();
  Future<void> setActiveService(int index) => AppPrefs.setActiveService(index);

  Future<int> navStyle() => AppPrefs.navStyle();
  Future<void> setNavStyle(int style) => AppPrefs.setNavStyle(style);

  Future<List<Map<String, dynamic>>> recentProducts() =>
      AppPrefs.recentProducts();
  Future<void> addRecentProduct(Map<String, dynamic> card) =>
      AppPrefs.addRecentProduct(card);
  Future<void> clearRecentProducts() => AppPrefs.clearRecentProducts();

  Future<List<String>> recentSearches() => AppPrefs.recentSearches();
  Future<void> addRecentSearch(String query) => AppPrefs.addRecentSearch(query);
  Future<void> clearRecentSearches() => AppPrefs.clearRecentSearches();

  Future<String?> homeLayoutCache() => AppPrefs.homeLayoutCache();
  Future<void> saveHomeLayoutCache(String jsonStr) =>
      AppPrefs.saveHomeLayoutCache(jsonStr);
  Future<void> clearHomeLayoutCache() => AppPrefs.clearHomeLayoutCache();

  Future<String> authRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_kRole) ?? 'customer';
    } catch (_) {
      return 'customer';
    }
  }

  Future<void> setAuthRole(String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kRole, role);
    } catch (_) {}
  }

  Future<void> clearAuthRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kRole);
    } catch (_) {}
  }

  Future<({Map<String, dynamic>? place, double? radiusKm})>
  marketScope() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final radius = prefs.getDouble(_kRadius);
      final rawPlace = prefs.getString(_kPlace);
      Map<String, dynamic>? place;
      if (rawPlace != null && rawPlace.isNotEmpty) {
        final decoded = jsonDecode(rawPlace);
        if (decoded is Map) place = Map<String, dynamic>.from(decoded);
      }
      return (place: place, radiusKm: radius);
    } catch (_) {
      return (place: null, radiusKm: null);
    }
  }

  Future<void> saveMarketScope(
    Map<String, dynamic>? placeJson,
    double radiusKm,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (placeJson == null) {
        await prefs.remove(_kPlace);
      } else {
        await prefs.setString(_kPlace, jsonEncode(placeJson));
      }
      await prefs.setDouble(_kRadius, radiusKm);
    } catch (_) {}
  }
}
