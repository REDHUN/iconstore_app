import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';

/// Loads Store home content, deals filtering by brand, new arrivals, and recently viewed items.
class ShopViewModel extends ChangeNotifier {
  final ShopRepository _repository;

  Map<String, dynamic>? _home;
  bool _loading = true;
  Object? _error;
  List<dynamic> _newArrivals = const [];
  List<Map<String, dynamic>> _recentlyViewed = const [];
  String? _selectedBrand;
  int _entranceKey = 0;
  final Set<int> _wishlistedIds = {};
  bool _disposed = false;

  ShopViewModel({ShopRepository? repository})
    : _repository = repository ?? resolve<ShopRepository>();

  Map<String, dynamic>? get home => _home;
  bool get loading => _loading;
  Object? get error => _error;
  List<dynamic> get newArrivals => _newArrivals;
  List<Map<String, dynamic>> get recentlyViewed => _recentlyViewed;
  String? get selectedBrand => _selectedBrand;
  int get entranceKey => _entranceKey;

  bool isWishlisted(int productId) => _wishlistedIds.contains(productId);

  List<dynamic> get banners => (_home?['banners'] ?? const []) as List;
  List<dynamic> get brands => (_home?['brands'] ?? const []) as List;
  List<dynamic> get newPhones => (_home?['new_phones'] ?? const []) as List;
  List<dynamic> get usedPhones => (_home?['used_phones'] ?? const []) as List;
  List<dynamic> get refurbishedPhones =>
      (_home?['refurbished_phones'] ?? const []) as List;
  List<dynamic> get usps => (_home?['usps'] ?? const []) as List;

  /// Categories not colliding with brand chip names.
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

  Future<void> load() async {
    if (_loading && _home != null) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final homeFuture = _repository.fetchHome();
      final arrivalsFuture = _repository
          .fetchProducts(page: 1, sort: 'newest')
          .then((d) => (d['items'] ?? const []) as List)
          .catchError((_) => const <dynamic>[]);
      final recentFuture = _repository.recentProducts();

      try {
        final data = await homeFuture;
        if (_disposed) return;
        _home = data;
        _entranceKey++;
        notifyListeners();
      } catch (e) {
        if (_disposed) return;
        _error = e;
        notifyListeners();
      }

      final loadedArrivals = await arrivalsFuture;
      final loadedRecent = await recentFuture;
      if (_disposed) return;
      _newArrivals = loadedArrivals;
      _recentlyViewed = loadedRecent;
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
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

  void toggleWishlist(int productId, bool wishlisted) {
    if (wishlisted) {
      _wishlistedIds.add(productId);
    } else {
      _wishlistedIds.remove(productId);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
