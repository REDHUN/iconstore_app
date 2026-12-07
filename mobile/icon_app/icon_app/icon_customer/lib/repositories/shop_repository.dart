import '../screens/shop/models/home_layout_model.dart';
import '../services/preferences_service.dart';
import '../services/shop_service.dart';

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

  Future<Map<String, dynamic>> fetchHome() => _service.fetchHome();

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
      throw StateError('Empty dynamic home layout response');
    }
    await saveCachedDynamicHome(parsed);
    return parsed;
  }

  Future<Map<String, dynamic>> fetchHomeVersion({
    String? platform,
    String layoutKey = 'store_home',
  }) => _service.fetchHomeVersion(platform: platform, layoutKey: layoutKey);

  Future<Map<String, dynamic>> fetchSectionProducts(
    int sectionId, {
    int page = 1,
    int limit = 20,
  }) => _service.fetchSectionProducts(sectionId, page: page, limit: limit);

  Future<
    ({
      Map<String, dynamic> home,
      List<dynamic> newArrivals,
      List<Map<String, dynamic>> recentlyViewed,
    })
  >
  loadStoreHome() async {
    final homeFuture = _service.fetchHome();
    final arrivalsFuture = _service
        .fetchProducts(page: 1, sort: 'newest')
        .then((v) => (v['items'] as List?) ?? const [])
        .catchError((_) => const <dynamic>[]);
    final recentFuture = recentProducts();

    final home = await homeFuture;
    final newArrivals = await arrivalsFuture;
    final recentlyViewed = await recentFuture;
    return (
      home: home,
      newArrivals: newArrivals,
      recentlyViewed: recentlyViewed,
    );
  }

  Future<List<Map<String, dynamic>>> recentProducts() async {
    try {
      return await _prefs.recentProducts();
    } catch (_) {
      return const [];
    }
  }

  Future<void> recordRecentProduct(Map<String, dynamic> card) =>
      _prefs.addRecentProduct(card);
  Future<void> clearRecentProducts() => _prefs.clearRecentProducts();

  Future<Map<String, dynamic>> fetchProducts({
    int page = 1,
    String? query,
    String? phoneType,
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
    brandId: brandId,
    categoryId: categoryId,
    collectionId: collectionId,
    minPrice: minPrice,
    maxPrice: maxPrice,
    sort: sort,
  );

  Future<Map<String, dynamic>> fetchProductDetail(int productId) =>
      _service.fetchProductDetail(productId);

  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> payload) =>
      _service.placeOrder(payload);

  Future<List<String>> recentSearches() => _prefs.recentSearches();
  Future<void> recordSearch(String query) => _prefs.addRecentSearch(query);
  Future<void> clearRecentSearches() => _prefs.clearRecentSearches();
}
