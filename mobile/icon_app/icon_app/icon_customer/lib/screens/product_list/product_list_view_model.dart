import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';
import '../../state/store_condition_scope.dart';
import 'phone_budget.dart';

/// Manages paginated product browsing, the brands, the budget, sort selection, and
/// search query.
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
  List<dynamic> _brands = const [];
  int? _brandId;
  String? _phoneType;
  double? _minPrice;
  double? _maxPrice;
  String? get phoneType => _phoneType;
  double? get minPrice => _minPrice;
  double? get maxPrice => _maxPrice;

  /// The price the list is narrowed to, or null.
  PhoneBudget? get budget => PhoneBudget.of(_minPrice, _maxPrice);

  // What the page was opened for.
  final String? _openedType;
  final int? _openedBrand;
  final PhoneBudget? _openedBudget;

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
  bool _answered = false;
  int? _total;
  Object? _error;
  bool _failed = false;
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
       _openedType = initialPhoneType,
       _openedBrand = initialBrandId,
       _openedBudget = PhoneBudget.of(initialMinPrice, initialMaxPrice),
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

  /// Whether the phones could not be read and there are none to show. Also while
  /// they are asked for again.
  bool get failed => _failed && _items.isEmpty;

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

  /// Whether the server has answered yet, and so whether it has brands to show.
  bool get answered => _answered;

  /// Whether the phones in the list are of more than one brand.
  bool get severalBrands {
    if (_brandId != null) return false;
    final names = {
      for (final item in _items)
        if (item is Map && item['brand'] != null) '${item['brand']}',
    };
    return names.length > 1;
  }

  /// How many phones the server has for this list. Null when it does not say.
  int? get total => _total;

  /// How many phones there are, also the ones that are still to be loaded. A
  /// server that does not say has the loaded ones counted.
  String get countText {
    if (_items.isEmpty) return '';
    final total = _total;
    final count = total ?? _items.length;
    final more = total == null && _hasMore ? '+' : '';
    return '$count$more ${count == 1 ? 'phone' : 'phones'}';
  }

  /// What the list is called, when the page was opened with the title [given].
  ///
  /// A list of one brand, or of all phones, has the name of the brand that is
  /// chosen now. One that was opened for a collection, a category, a budget or a
  /// condition keeps its title whatever brand is chosen: it is still that list.
  String titleFor(String? given) {
    if (_keepsTitle) return given ?? 'Store phones';
    if (_brandId == null) {
      return _openedBrand == null && given != null && !_openedForPart
          ? given
          : 'All phones';
    }
    for (final brand in _brands) {
      if (brand is Map && brand['id'] == _brandId) return '${brand['name']}';
    }
    // Its name comes with the first answer.
    return given ?? 'Store phones';
  }

  /// Opened for a price or a condition, which can both be taken off again.
  bool get _openedForPart => _openedType != null || _openedBudget != null;

  bool get _keepsTitle =>
      (categoryId != null && !_categoryCleared) ||
      collectionId != null ||
      (_openedType != null && _phoneType == _openedType) ||
      (_openedBudget != null && budget == _openedBudget);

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
      _total = null;
      _hasMore = true;
      // The top stays in sight, so the phones can be sorted from far down.
      if (scrollController.hasClients && scrollController.offset > 0) {
        scrollController.jumpTo(0);
      }
    }
    notifyListeners();
    try {
      final data = await _ask(page: _page, min: _minPrice, max: _maxPrice);
      if (_disposed || req != _requestId) return;
      _items.addAll((data['items'] as List?) ?? const []);
      _brands = (data['brands'] as List?) ?? const [];
      _hasMore = data['has_more'] == true;
      _total = (data['total'] as num?)?.toInt();
      _answered = true;
      _failed = false;
      _page += 1;
    } catch (e) {
      if (_disposed || req != _requestId) return;
      _error = e;
      _failed = _items.isEmpty;
    } finally {
      if (!_disposed && req == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<Map<String, dynamic>> _ask({
    required int page,
    required double? min,
    required double? max,
  }) => _repository.fetchProducts(
    page: page,
    query: searchController.text.trim(),
    brandId: _brandId,
    categoryId: _categoryCleared ? null : categoryId,
    collectionId: collectionId,
    minPrice: min,
    maxPrice: max,
    sort: _sort,
    phoneType: _phoneType,
    phoneTypes: phoneTypes,
  );

  /// How many phones the list would have with [budget] and everything else as it
  /// is. Null when that cannot be told.
  Future<int?> countWith(PhoneBudget? budget) async {
    try {
      final data = await _ask(page: 1, min: budget?.min, max: budget?.max);
      return (data['total'] as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }

  void setBudget(PhoneBudget? value) {
    if (value == budget) return;
    _minPrice = value?.min;
    _maxPrice = value?.max;
    load(reset: true);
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
