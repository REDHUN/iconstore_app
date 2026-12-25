import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';
import '../../state/store_condition_scope.dart';

/// Manages paginated product browsing, brand chips, sort selection, search query, and wishlist marks.
class ProductListViewModel extends ChangeNotifier {
  static const Map<String, String> sortOptions = {
    'featured': 'Featured',
    'price_asc': 'Price: low to high',
    'price_desc': 'Price: high to low',
    'discount': 'Biggest savings',
    'newest': 'Newest',
  };

  final ShopRepository _repository;

  /// The Store tab's conditions, so a listing opened from iCON Renewed pages
  /// through renewed stock. Empty for a listing opened from outside the Store.
  final List<String> phoneTypes;

  final int? categoryId;
  final String? categoryPhoneType;
  final int? collectionId;
  bool _categoryCleared = false;

  final TextEditingController searchController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final List<dynamic> _items = [];
  final Set<int> _wishlistedIds = {};
  List<dynamic> _brands = const [];
  int? _brandId;
  String? _phoneType;
  double? _minPrice;
  double? _maxPrice;
  String? get phoneType => _phoneType;
  double? get minPrice => _minPrice;
  double? get maxPrice => _maxPrice;

  void selectPhoneType(String? value) {
    if (_phoneType == value) return;
    _phoneType = value;
    if (categoryPhoneType != null && value != categoryPhoneType) {
      _categoryCleared = true;
    }
    load(reset: true);
  }

  String _sort = 'featured';
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;
  int _requestId = 0;
  bool _disposed = false;

  ProductListViewModel({
    this.categoryId,
    this.categoryPhoneType,
    this.collectionId,
    String? initialPhoneType,
    int? initialBrandId,
    double? initialMinPrice,
    double? initialMaxPrice,
    String? initialSort,
    String? initialQuery,
    ShopRepository? repository,
    List<String>? phoneTypes,
  }) : phoneTypes = phoneTypes ?? resolve<StoreConditionScope>().types,
       _phoneType = initialPhoneType,
       _brandId = initialBrandId,
       _minPrice = initialMinPrice,
       _maxPrice = initialMaxPrice,
       _sort = sortOptions.containsKey(initialSort) ? initialSort! : 'featured',
       _repository = repository ?? resolve<ShopRepository>() {
    searchController.text = initialQuery ?? '';
    scrollController.addListener(_onScroll);
  }

  List<dynamic> get items => List.unmodifiable(_items);
  List<dynamic> get brands => _brands;
  int? get brandId => _brandId;
  String get sort => _sort;
  String get sortLabel => sortOptions[_sort] ?? 'Featured';
  bool get hasMore => _hasMore;
  bool get loading => _loading;
  Object? get error => _error;
  String get query => searchController.text.trim();

  /// Whether the shopper has narrowed the list, by search or by a filter. What
  /// the list was opened for, a collection or a category, is not a filter:
  /// clearing the filters leaves it in place.
  bool get isFiltered =>
      query.isNotEmpty ||
      _brandId != null ||
      _phoneType != null ||
      _minPrice != null ||
      _maxPrice != null;

  /// Whether the list shows only a part of the tab's phones even unfiltered.
  bool get isPartOfStore => categoryId != null || collectionId != null;

  String get countText => _items.isEmpty
      ? ''
      : '${_items.length}${_hasMore ? '+' : ''} ${_items.length == 1 ? 'phone' : 'phones'}';

  bool isWishlisted(int productId) => _wishlistedIds.contains(productId);

  void toggleWishlist(int productId, bool wishlisted) {
    if (wishlisted) {
      _wishlistedIds.add(productId);
    } else {
      _wishlistedIds.remove(productId);
    }
    notifyListeners();
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    if (scrollController.position.pixels >
        scrollController.position.maxScrollExtent - 300) {
      load();
    }
  }

  Future<void> load({bool reset = false}) async {
    if (!reset && (_loading || !_hasMore)) return;
    final req = ++_requestId;
    _loading = true;
    _error = null;
    if (reset) {
      _page = 1;
      _items.clear();
      _hasMore = true;
    }
    notifyListeners();
    try {
      final data = await _repository.fetchProducts(
        page: _page,
        query: searchController.text.trim(),
        brandId: _brandId,
        categoryId: _categoryCleared ? null : categoryId,
        collectionId: collectionId,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        sort: _sort,
        phoneType: _phoneType,
        phoneTypes: phoneTypes,
      );
      if (_disposed || req != _requestId) return;
      _items.addAll((data['items'] as List?) ?? const []);
      _brands = (data['brands'] as List?) ?? const [];
      _hasMore = data['has_more'] == true;
      _page += 1;
    } catch (e) {
      if (_disposed || req != _requestId) return;
      _error = e;
    } finally {
      if (!_disposed && req == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void selectBrand(int? id) {
    if (_brandId == id) return;
    _brandId = id;
    load(reset: true);
  }

  void setSort(String value) {
    if (value == _sort) return;
    _sort = value;
    load(reset: true);
  }

  void clearFilters() {
    searchController.clear();
    _brandId = null;
    _phoneType = null;
    _minPrice = null;
    _maxPrice = null;
    load(reset: true);
  }

  void onSearchChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }
}
