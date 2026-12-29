import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/market_repository.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';

/// Warms the shared [MarketState] when Market opens, and -- in the classic
/// navigation layout only -- owns which of the marketplace's own five tabs is
/// showing. The one-bar layout has no such tabs and leaves [tab] at 0.
class MarketTabViewModel extends ChangeNotifier {
  final MarketState _market;
  int _tab = 0;

  MarketTabViewModel(this._market);

  int get tab => _tab;

  void init() {
    _market.init();
    _market.refreshUnread();
  }

  bool selectTab(int index) {
    if (index == _tab) return false;
    _tab = index;
    notifyListeners();
    return true;
  }

  void forceTab(int index) {
    if (_tab == index) return;
    _tab = index;
    notifyListeners();
  }
}

/// Manages Marketplace browse feed pagination, search, location scope sync, and filters.
class BrowseListingsViewModel extends ChangeNotifier {
  static const Map<String, String> baseSorts = {
    'newest': 'Newest first',
    'price_asc': 'Price: low to high',
    'price_desc': 'Price: high to low',
  };
  static const Map<String, String> nearestSort = {'nearest': 'Nearest first'};

  final MarketState _market;
  final MarketRepository _repository;

  final TextEditingController searchController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final List<dynamic> _items = [];
  List<dynamic> _brands = const [];
  int? _brandId;
  String _sort = 'newest';
  String? _condition;
  String? _storage;
  bool _inspectedOnly = false;
  bool _hasBill = false;
  bool _hasBox = false;
  int? _minPrice;
  int? _maxPrice;
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  bool _refreshing = false;
  Object? _error;
  bool _failed = false;
  String? _loadedScope;
  bool _disposed = false;

  /// Counts what has been asked for, so that an answer that comes after a newer
  /// question is thrown away. Two filters pressed one after the other would
  /// otherwise both fill the list.
  int _asked = 0;

  BrowseListingsViewModel({
    required MarketState marketState,
    MarketRepository? repository,
  }) : _market = marketState,
       _repository = repository ?? resolve<MarketRepository>() {
    _loadedScope = _scopeKey;
    _market.addListener(_onMarketChanged);
    scrollController.addListener(_onScroll);
  }

  List<dynamic> get items => List.unmodifiable(_items);

  /// The feed as a buyer reads it: everyone's ads but your own.
  ///
  /// Your own sit in their own section at the top of the feed, where you can
  /// renew or mark them sold. Leaving them in the grid as well would list the
  /// same ad twice on one screen. The server still sends them — it is one
  /// public feed, and the pages are counted there — so the hiding is done
  /// here, where the section that replaces them is.
  List<dynamic> get othersItems => List.unmodifiable(
    _items.where((raw) => raw is! Map || raw['is_mine'] != true),
  );

  /// How many of the loaded ads are the viewer's own.
  int get mineInFeed =>
      _items.length -
      _items.where((raw) => raw is! Map || raw['is_mine'] != true).length;

  List<dynamic> get brands => _brands;
  int? get brandId => _brandId;
  String get sort => _sort;
  String? get condition => _condition;
  String? get storage => _storage;
  bool get inspectedOnly => _inspectedOnly;
  bool get hasBill => _hasBill;
  bool get hasBox => _hasBox;
  int? get minPrice => _minPrice;
  int? get maxPrice => _maxPrice;
  bool get loading => _loading;
  Object? get error => _error;

  /// Whether the phones could not be read and there are none to show. Also while
  /// they are asked for again.
  bool get failed => _failed && _items.isEmpty;

  /// Whether the server has more phones than are in the list so far.
  bool get hasMore => _hasMore;

  String get _scopeKey {
    final p = _market.place;
    return p == null ? 'all' : '${p.lat},${p.lng},${_market.radiusKm}';
  }

  /// How many filters are on, as the buttons show them: a price is one however
  /// it is written, and so are a bill and a box together. The order of the list
  /// is not a filter; it is named beside the list.
  int get filterCount => [
    _brandId != null,
    _condition != null,
    _storage != null,
    _minPrice != null || _maxPrice != null,
    _inspectedOnly,
    _hasBill || _hasBox,
  ].where((b) => b).length;

  bool get hasChipNarrowing =>
      _brandId != null ||
      _condition != null ||
      _storage != null ||
      _minPrice != null ||
      _maxPrice != null ||
      _inspectedOnly ||
      _hasBill ||
      _hasBox;

  bool isBudgetSelected(int? min, int? max) =>
      _minPrice == min && _maxPrice == max;

  bool get hasAnyFilter =>
      searchController.text.isNotEmpty ||
      _brandId != null ||
      _market.hasPlace ||
      filterCount > 0;

  String get sortLabel =>
      baseSorts[_sort] ?? nearestSort[_sort] ?? 'Newest first';

  void _onScroll() {
    if (!scrollController.hasClients) return;
    if (scrollController.position.pixels >
        scrollController.position.maxScrollExtent - 300) {
      load();
    }
  }

  void _onMarketChanged() {
    if (_disposed) return;
    final nextScope = _scopeKey;
    if (_loadedScope != nextScope) {
      _loadedScope = nextScope;
      load(reset: true);
    }
  }

  Map<String, dynamic> _query(int page) => {
    'page': page,
    'q': searchController.text.trim(),
    'brand_id': _brandId,
    'sort': _sort,
    'condition': _condition,
    'storage': _storage,
    'min_price': _minPrice,
    'max_price': _maxPrice,
    'inspected': _inspectedOnly ? '1' : null,
    'has_bill': _hasBill ? '1' : null,
    'has_box': _hasBox ? '1' : null,
    ..._market.scopeQuery,
  };

  Future<void> load({bool reset = false}) async {
    if (!reset && (_loading || _refreshing || !_hasMore)) return;
    final asked = ++_asked;
    _loading = true;
    _refreshing = false;
    _error = null;
    if (reset) {
      _page = 1;
      _items.clear();
      _hasMore = true;
    }
    notifyListeners();

    try {
      final data = await _repository.fetchListings(_query(_page));
      if (_disposed || asked != _asked) return;
      final fetched = (data['items'] as List?) ?? const [];
      _market.syncSaved(fetched);
      _items.addAll(fetched);
      if (data['brands'] != null) _brands = data['brands'] as List;
      _hasMore = data['has_more'] == true;
      if (data['sort'] is String) _sort = data['sort'] as String;
      _failed = false;
      _page += 1;
    } catch (e) {
      if (_disposed || asked != _asked) return;
      _error = e;
      _failed = _items.isEmpty;
    } finally {
      if (!_disposed && asked == _asked) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Asks again for the phones that are in the list and puts the answer in their
  /// place, without emptying it first: a buyer who comes back from a phone stays
  /// where they were. When it does not succeed the list is left as it is.
  Future<void> refresh() async {
    if (_items.isEmpty) return load(reset: true);
    if (_loading || _refreshing) return;
    final asked = ++_asked;
    final pages = _page - 1;
    _refreshing = true;
    try {
      final fresh = <dynamic>[];
      var more = true;
      var page = 1;
      while (page <= pages && more) {
        final data = await _repository.fetchListings(_query(page));
        if (_disposed || asked != _asked) return;
        fresh.addAll((data['items'] as List?) ?? const []);
        if (data['brands'] != null) _brands = data['brands'] as List;
        more = data['has_more'] == true;
        page += 1;
      }
      _items
        ..clear()
        ..addAll(fresh);
      _page = page;
      _hasMore = more;
      _market.syncSaved(fresh);
      notifyListeners();
    } catch (_) {
      // Nothing was asked for by hand, so nothing is said about it.
    } finally {
      if (asked == _asked) _refreshing = false;
    }
  }

  void clearChipNarrowing() {
    _brandId = null;
    _condition = null;
    _storage = null;
    _minPrice = null;
    _maxPrice = null;
    _inspectedOnly = false;
    _hasBill = false;
    _hasBox = false;
    load(reset: true);
  }

  void toggleBudget(int? min, int? max) {
    if (_minPrice == min && _maxPrice == max) {
      _minPrice = null;
      _maxPrice = null;
    } else {
      _minPrice = min;
      _maxPrice = max;
    }
    load(reset: true);
  }

  void clearPriceRange() {
    _minPrice = null;
    _maxPrice = null;
    load(reset: true);
  }

  void clearStorage() {
    _storage = null;
    load(reset: true);
  }

  void toggleBrand(int id) {
    _brandId = _brandId == id ? null : id;
    load(reset: true);
  }

  void toggleCondition(String key) {
    _condition = _condition == key ? null : key;
    load(reset: true);
  }

  void toggleInspected() {
    _inspectedOnly = !_inspectedOnly;
    load(reset: true);
  }

  void toggleHasBill() {
    _hasBill = !_hasBill;
    load(reset: true);
  }

  void toggleHasBox() {
    _hasBox = !_hasBox;
    load(reset: true);
  }

  /// "Bill + Box" is one button for the two of them.
  void toggleBillAndBox() {
    final on = !(_hasBill && _hasBox);
    _hasBill = on;
    _hasBox = on;
    load(reset: true);
  }

  void setSort(String value) {
    if (_sort == value) return;
    _sort = value;
    load(reset: true);
  }

  void applyFilterSheet({
    required String sort,
    required int? brandId,
    required String? condition,
    required String? storage,
    required bool inspectedOnly,
    required bool hasBill,
    required bool hasBox,
    required int? minPrice,
    required int? maxPrice,
  }) {
    _sort = sort;
    _brandId = brandId;
    _condition = condition;
    _storage = storage;
    _inspectedOnly = inspectedOnly;
    _hasBill = hasBill;
    _hasBox = hasBox;
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    load(reset: true);
  }

  void clearAllFilters() {
    searchController.clear();
    _brandId = null;
    _condition = null;
    _storage = null;
    _minPrice = null;
    _maxPrice = null;
    _inspectedOnly = false;
    _hasBill = false;
    _hasBox = false;
    _sort = 'newest';
    _market.setPlace(null);
    load(reset: true);
  }

  Future<Map<String, dynamic>> saveCurrentSearch() async {
    final p = _market.place;
    return _repository.createSavedSearch({
      'q': searchController.text.trim(),
      'brand_id': _brandId,
      'condition': _condition,
      'storage': _storage,
      'min_price': _minPrice,
      'max_price': _maxPrice,
      'inspected': _inspectedOnly,
      'has_bill': _hasBill,
      'has_box': _hasBox,
      if (p != null) ...{
        'lat': p.lat,
        'lng': p.lng,
        'radius_km': _market.radiusKm,
        'place_name': p.name,
        'city': p.city.isNotEmpty ? p.city : p.name,
      },
    });
  }

  Future<List<dynamic>> fetchSavedSearches() =>
      _repository.fetchSavedSearches();

  Future<void> deleteSavedSearch(int id) => _repository.deleteSavedSearch(id);

  Future<void> applySavedSearch(Map<String, dynamic> s) async {
    searchController.text = '${s['q'] ?? ''}';
    _brandId = s['brand_id'] as int?;
    _condition = s['condition'] as String?;
    _storage = s['storage'] as String?;
    _minPrice = s['min_price'] as int?;
    _maxPrice = s['max_price'] as int?;
    _inspectedOnly = s['inspected'] == true;
    _hasBill = s['has_bill'] == true;
    _hasBox = s['has_box'] == true;
    if (s['lat'] is num && s['lng'] is num) {
      await _market.setPlace(
        MarketPlace(
          lat: (s['lat'] as num).toDouble(),
          lng: (s['lng'] as num).toDouble(),
          name: '${s['place_name'] ?? s['city'] ?? 'Saved area'}',
          city: '${s['city'] ?? ''}',
        ),
        radiusKm: (s['radius_km'] as num?)?.toDouble(),
      );
    }
    load(reset: true);
  }

  @override
  void dispose() {
    _disposed = true;
    _market.removeListener(_onMarketChanged);
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }
}

/// Manages saved shortlist loading and automatic refresh when auth or saved IDs change.
class SavedListingsViewModel extends ChangeNotifier {
  final AuthState _auth;
  final MarketState _market;
  final MarketRepository _repository;

  bool _loading = true;
  Object? _error;
  List<dynamic> _items = const [];
  int _knownSavedCount = -1;
  bool _knownLoggedIn = false;
  bool _disposed = false;

  SavedListingsViewModel({
    required AuthState authState,
    required MarketState marketState,
    MarketRepository? repository,
  }) : _auth = authState,
       _market = marketState,
       _repository = repository ?? resolve<MarketRepository>() {
    _knownLoggedIn = _auth.loggedIn;
    _knownSavedCount = _market.savedIds.length;
    _auth.addListener(_onDependencyChanged);
    _market.addListener(_onDependencyChanged);
  }

  bool get loggedIn => _auth.loggedIn;
  bool get loading => _loading;
  Object? get error => _error;
  List<dynamic> get items => _items;

  void _onDependencyChanged() {
    if (_disposed) return;
    final loggedInNow = _auth.loggedIn;
    final savedNow = _market.savedIds.length;
    if (loggedInNow != _knownLoggedIn || savedNow != _knownSavedCount) {
      _knownLoggedIn = loggedInNow;
      _knownSavedCount = savedNow;
      load();
    }
  }

  Future<void> load() async {
    if (!_auth.loggedIn) {
      if (_disposed) return;
      _loading = false;
      _error = null;
      _items = const [];
      notifyListeners();
      return;
    }
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final items = await _repository.fetchSavedListings();
      if (_disposed) return;
      _market.syncSaved(items);
      _knownSavedCount = _market.savedIds.length;
      _items = items;
    } catch (e) {
      if (_disposed) return;
      _error = e;
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_onDependencyChanged);
    _market.removeListener(_onDependencyChanged);
    super.dispose();
  }
}
