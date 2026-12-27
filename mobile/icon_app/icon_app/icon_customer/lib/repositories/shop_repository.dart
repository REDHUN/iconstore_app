import 'dart:convert';

import '../screens/shop/models/home_layout_model.dart';
import '../services/preferences_service.dart';
import '../services/shop_service.dart';

/// The server answered, and has no sections for this page: it has never been
/// published. The page is then drawn the old way, but what came with the empty
/// layout, the header above all, still counts.
class EmptyHomeLayout extends StateError {
  final HomeLayoutResponse layout;

  EmptyHomeLayout(this.layout) : super('Empty dynamic home layout response');
}

/// Repository for the iCON Store: server-driven home layouts, caching,
/// collections, catalogue search/filtering, product detail, local history and checkout.
class ShopRepository {
  final ShopService _service;
  final PreferencesService _prefs;

  ShopRepository(this._service, this._prefs);

  Future<bool> isOnboardingComplete() => _prefs.onboardingComplete();
  Future<void> markOnboardingComplete() => _prefs.setOnboardingComplete();

  Future<int> getActiveService() => _prefs.activeService();
  Future<void> setActiveService(int index) => _prefs.setActiveService(index);

  Future<int> getNavStyle() => _prefs.navStyle();
  Future<void> setNavStyle(int style) => _prefs.setNavStyle(style);

  Future<Map<String, dynamic>> fetchHome({
    List<String> phoneTypes = const [],
  }) => _service.fetchHome(phoneTypes: phoneTypes);

  Future<HomeLayoutResponse?> getCachedDynamicHome() async {
    final raw = await _prefs.homeLayoutCache();
    return HomeLayoutResponse.tryDecode(raw);
  }

  Future<void> saveCachedDynamicHome(HomeLayoutResponse layout) async {
    if (layout.sections.isEmpty) return;
    await _prefs.saveHomeLayoutCache(layout.encode());
  }

  Future<HomeLayoutResponse> fetchDynamicHome({
    String? platform,
    String? appVersion,
    String layoutKey = 'store_home',
  }) async {
    final data = await _service.fetchDynamicHome(
      platform: platform,
      appVersion: appVersion,
      layoutKey: layoutKey,
    );
    final parsed = HomeLayoutResponse.fromJson(
      data,
      fetchedAtUtc: DateTime.now().toUtc(),
    );
    if (parsed.sections.isEmpty) {
      throw EmptyHomeLayout(parsed);
    }
    if (layoutKey == 'store_home') {
      await saveCachedDynamicHome(parsed);
    }
    return parsed;
  }

  Future<Map<String, dynamic>> fetchHomeVersion({
    String? platform,
    String layoutKey = 'store_home',
  }) => _service.fetchHomeVersion(platform: platform, layoutKey: layoutKey);

  Future<Map<String, dynamic>> fetchAppTheme() => _service.fetchAppTheme();

  /// The theme the app wore last, for the next start.
  Future<Map<String, dynamic>?> keptAppTheme() async {
    try {
      final kept = jsonDecode(await _prefs.appTheme() ?? 'null');
      return kept is Map ? Map<String, dynamic>.from(kept) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> keepAppTheme(Map<String, dynamic>? theme) =>
      _prefs.setAppTheme(theme == null ? null : jsonEncode(theme));

  Future<Map<String, dynamic>> fetchSectionProducts(
    int sectionId, {
    int page = 1,
    int limit = 20,
  }) => _service.fetchSectionProducts(sectionId, page: page, limit: limit);

  Future<({Map<String, dynamic> home, List<dynamic> newArrivals})>
  loadStoreHome() async {
    final homeFuture = _service.fetchHome();
    final arrivalsFuture = _service
        .fetchProducts(page: 1, sort: 'newest')
        .then((v) => (v['items'] as List?) ?? const [])
        .catchError((_) => const <dynamic>[]);

    final home = await homeFuture;
    final newArrivals = await arrivalsFuture;
    return (home: home, newArrivals: newArrivals);
  }

  Future<Map<String, dynamic>> fetchProducts({
    int page = 1,
    String? query,
    String? phoneType,
    List<String> phoneTypes = const [],
    int? brandId,
    int? categoryId,
    int? collectionId,
    double? minPrice,
    double? maxPrice,
    String sort = 'featured',
  }) => _service.fetchProducts(
    page: page,
    query: query,
    phoneType: phoneType,
    phoneTypes: phoneTypes,
    brandId: brandId,
    categoryId: categoryId,
    collectionId: collectionId,
    minPrice: minPrice,
    maxPrice: maxPrice,
    sort: sort,
  );

  Future<Map<String, dynamic>> fetchProductDetail(int productId) =>
      _service.fetchProductDetail(productId);

  Future<List<int>> fetchStockAlerts() => _service.fetchStockAlerts();
  Future<void> createStockAlert(int productId) =>
      _service.createStockAlert(productId);
  Future<void> cancelStockAlert(int productId) =>
      _service.cancelStockAlert(productId);

  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> payload) =>
      _service.placeOrder(payload);

  Future<List<String>> recentSearches() => _prefs.recentSearches();
  Future<void> recordSearch(String query) => _prefs.addRecentSearch(query);
  Future<void> clearRecentSearches() => _prefs.clearRecentSearches();
}
