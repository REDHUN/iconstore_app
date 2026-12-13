import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../state/wishlist_controller.dart';
import '../../repositories/shop_repository.dart';
import 'models/home_layout_model.dart';

/// Loads Store home content via Server-Driven UI (`/api/v1/home`) with local
/// cache-first rendering, version checking, background refresh, and backward-
/// compatible `/api/v1/shop/home` fallback.
class ShopViewModel extends ChangeNotifier {
  final ShopRepository _repository;

  HomeLayoutResponse? _layout;
  Map<String, dynamic>? _home;
  bool _loading = true;
  bool _fromCache = false;
  Object? _error;
  List<dynamic> _newArrivals = const [];
  List<Map<String, dynamic>> _recentlyViewed = const [];
  String? _selectedBrand;
  int _entranceKey = 0;
  bool _disposed = false;

  /// Which phones are hearted, one flag per phone.
  ///
  /// Deliberately *not* notified through this model: the home page sits inside
  /// one listener, so telling the model a heart changed rebuilt the entire
  /// scroll view. The model still owns the data — [WishlistController.onChanged]
  /// reports every change back here — but only the card that was tapped is told
  /// to redraw.
  late final WishlistController wishlist = WishlistController(
    onChanged: _recordWishlist,
  );
  final Set<int> _wishlistedIds = {};

  ShopViewModel({ShopRepository? repository})
    : _repository = repository ?? resolve<ShopRepository>();

  HomeLayoutResponse? get layout => _layout;
  Map<String, dynamic>? get home => _home;
  bool get loading => _loading;
  bool get fromCache => _fromCache;
  Object? get error => _error;
  bool get hasDynamicLayout => _layout != null && _layout!.sections.isNotEmpty;
  bool get hasContent => hasDynamicLayout || _home != null;
  Duration get serverClockOffset => _layout?.serverClockOffset ?? Duration.zero;
  List<dynamic> get newArrivals => _newArrivals;
  List<Map<String, dynamic>> get recentlyViewed => _recentlyViewed;
  String? get selectedBrand => _selectedBrand;
  int get entranceKey => _entranceKey;

  bool isWishlisted(int productId) => _wishlistedIds.contains(productId);

  /// Records what the controller reports, so the model stays the thing that
  /// knows the answer. No [notifyListeners]: see [wishlist].
  void _recordWishlist(int productId, bool wishlisted) {
    if (wishlisted) {
      _wishlistedIds.add(productId);
    } else {
      _wishlistedIds.remove(productId);
    }
  }

  List<dynamic> get banners => (_home?['banners'] ?? const []) as List;
  List<dynamic> get brands => (_home?['brands'] ?? const []) as List;
  List<dynamic> get newPhones => (_home?['new_phones'] ?? const []) as List;
  List<dynamic> get usedPhones => (_home?['used_phones'] ?? const []) as List;
  List<dynamic> get refurbishedPhones =>
      (_home?['refurbished_phones'] ?? const []) as List;
  List<dynamic> get usps => (_home?['usps'] ?? const []) as List;

  /// Categories not colliding with brand chip names (for legacy `/shop/home`).
  List<dynamic> get categories {
    final cats = (_home?['categories'] ?? const []) as List;
    if (brands.isEmpty) return cats;
    final brandNames = {
      for (final b in brands) '${(b as Map)['name']}'.trim().toLowerCase(),
    };
    return [
      for (final c in cats)
        if (!brandNames.contains('${(c as Map)['name']}'.trim().toLowerCase()))
          c,
    ];
  }

  List<dynamic> get filteredDeals {
    final allDeals = (_home?['deals'] ?? const []) as List;
    if (_selectedBrand == null) return allDeals;
    return allDeals
        .where((e) => '${(e as Map)['brand']}' == _selectedBrand)
        .toList();
  }

  num get dealCount {
    if (_selectedBrand == null) return (_home?['total'] ?? 0) as num;
    return filteredDeals.length;
  }

  int? brandIdFor(String? name) {
    if (name == null) return null;
    for (final b in brands) {
      if ('${(b as Map)['name']}' == name) return b['id'] as int?;
    }
    return null;
  }

  static String _currentPlatform() {
    if (kIsWeb) return 'web';
    try {
      if (Platform.isAndroid) return 'android';
      if (Platform.isIOS) return 'ios';
    } catch (_) {}
    return 'all';
  }

  Future<void> load({bool forceRefresh = false}) async {
    if (_loading && hasContent && !forceRefresh) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      // 1. Fire cache read, recently viewed, and live SDUI fetch in parallel.
      //    Cache and recent-views attach via .then so unmocked SharedPreferences
      //    or slow disk reads never block the network fetch.
      _repository.recentProducts().then((loadedRecent) {
        if (_disposed) return;
        _recentlyViewed = loadedRecent;
        notifyListeners();
      });

      if (_layout == null && _home == null) {
        _repository.getCachedDynamicHome().then((cached) {
          if (_disposed || _layout != null || _home != null) return;
          if (cached != null && cached.sections.isNotEmpty) {
            _layout = cached;
            _fromCache = true;
            _entranceKey++;
            notifyListeners();
          }
        });
      }

      // 2. Fetch live published server-driven configuration.
      var dynamicSucceeded = false;
      try {
        final remote = await _repository.fetchDynamicHome(
          platform: _currentPlatform(),
          appVersion: '1.0.0',
        );
        if (_disposed) return;
        final versionChanged =
            _layout == null ||
            _layout!.layoutVersion != remote.layoutVersion ||
            _layout!.sections.length != remote.sections.length;
        _layout = remote;
        _fromCache = false;
        _error = null;
        if (versionChanged) _entranceKey++;
        dynamicSucceeded = true;
      } catch (dynamicErr) {
        if (_disposed) return;
        // 3. Fall back to legacy `/shop/home` when backend doesn't serve `/home`
        //    or when no cache exists yet. Never replace a valid cache with failure.
        if (_layout == null) {
          try {
            final homeFuture = _repository.fetchHome();
            final arrivalsFuture = _repository
                .fetchProducts(page: 1, sort: 'newest')
                .then((d) => (d['items'] ?? const []) as List)
                .catchError((_) => const <dynamic>[]);
            final data = await homeFuture;
            if (_disposed) return;
            _home = data;
            _error = null;
            _entranceKey++;
            notifyListeners();
            final arrivals = await arrivalsFuture;
            if (_disposed) return;
            _newArrivals = arrivals;
          } catch (legacyErr) {
            if (_disposed) return;
            _error = legacyErr;
          }
        } else {
          // Keep showing cached layout safely while offline/failing.
          _fromCache = true;
          if (kDebugMode) {
            debugPrint('Home refresh skipped (using cache): $dynamicErr');
          }
        }
      }

      if (dynamicSucceeded && _home != null) {
        _home = null;
      }
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Checks whether the cached layout expired or a newer published version exists.
  Future<void> refreshIfNeeded() async {
    if (_disposed || _loading) return;
    final current = _layout;
    if (current == null) {
      await load();
      return;
    }
    if (!current.isExpiredAt(DateTime.now().toUtc())) return;
    try {
      final meta = await _repository.fetchHomeVersion(
        platform: _currentPlatform(),
      );
      if (_disposed) return;
      final remoteVersion = (meta['layout_version'] as num?)?.toInt();
      if (remoteVersion == null || remoteVersion != current.layoutVersion) {
        await load(forceRefresh: true);
      }
    } catch (_) {
      // Background refresh failures stay silent while valid cache is displayed.
    }
  }

  Future<void> refreshRecentlyViewed() async {
    final recent = await _repository.recentProducts();
    if (_disposed) return;
    _recentlyViewed = recent;
    notifyListeners();
  }

  Future<void> clearRecentlyViewed() async {
    await _repository.clearRecentProducts();
    if (_disposed) return;
    _recentlyViewed = const [];
    notifyListeners();
  }

  Future<void> recordProductVisit(Map<String, dynamic> product) async {
    await _repository.recordRecentProduct(product);
  }

  void selectBrand(String? brand) {
    if (_selectedBrand == brand) return;
    _selectedBrand = brand;
    notifyListeners();
  }

  void toggleWishlist(int productId, bool wishlisted) =>
      wishlist.set(productId, wishlisted);

  @override
  void dispose() {
    _disposed = true;
    wishlist.dispose();
    super.dispose();
  }
}
