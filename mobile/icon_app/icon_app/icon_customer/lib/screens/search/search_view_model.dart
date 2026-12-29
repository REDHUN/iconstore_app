import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';
import '../../state/store_condition_scope.dart';
import 'search_filters.dart';

/// Manages debounced product search, stale-response guarding, recent queries, and product visit logging.
class SearchViewModel extends ChangeNotifier {
  static const Duration _debounce = Duration(milliseconds: 320);
  static const int _minQueryLength = 2;
  static const List<String> suggestedBrands = [
    'iPhone',
    'Samsung Galaxy',
    'OnePlus',
    'Xiaomi',
    'Google Pixel',
  ];

  final ShopRepository _repository;

  /// The Store tab the search was opened from: searching "iPhone" on iCON
  /// Renewed returns renewed iPhones, and on Brand New sealed ones. Empty
  /// searches the whole catalogue, which is right for a search opened from
  /// outside the Store.
  final List<String> phoneTypes;

  final TextEditingController controller = TextEditingController();

  Timer? _timer;
  int _requestId = 0;

  List<dynamic>? _results;
  SearchFilters _filters = const SearchFilters.empty();
  bool _loading = false;
  Object? _error;
  List<String> _recent = const [];
  bool _disposed = false;

  SearchViewModel({
    String? initialQuery,
    ShopRepository? repository,
    List<String>? phoneTypes,
  }) : phoneTypes = phoneTypes ?? resolve<StoreConditionScope>().types,
       _repository = repository ?? resolve<ShopRepository>() {
    _loadRecent();
    final initial = initialQuery?.trim() ?? '';
    if (initial.isNotEmpty) {
      controller.text = initial;
      _search(initial);
    }
  }

  /// Everything the search returned, before the filters.
  List<Map<String, dynamic>> get allResults => [
    for (final r in _results ?? const []) Map<String, dynamic>.from(r as Map),
  ];

  /// What the shopper is looking at: the results the filters admit.
  List<Map<String, dynamic>>? get results =>
      _results == null ? null : allResults.where(_filters.admits).toList();

  SearchFilters get filters => _filters;

  set filters(SearchFilters value) {
    _filters = value;
    notifyListeners();
  }

  /// Options for one facet, counted over everything the search returned.
  List<FacetOption> optionsFor(SearchFacet facet) =>
      _filters.optionsFor(facet, allResults);

  void toggleFilter(SearchFacet facet, String value) {
    filters = _filters.toggle(facet, value);
  }

  void clearFilters() {
    filters = const SearchFilters.empty();
  }

  bool get loading => _loading;
  Object? get error => _error;
  List<String> get recent => _recent;
  String get query => controller.text.trim();

  Future<void> _loadRecent() async {
    final items = await _repository.recentSearches();
    if (_disposed) return;
    _recent = items;
    notifyListeners();
  }

  void onChanged(String value) {
    _timer?.cancel();
    final q = value.trim();
    if (q.length < _minQueryLength) {
      _results = null;
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    _timer = Timer(_debounce, () => _search(q));
  }

  Future<void> _search(String q) async {
    final id = ++_requestId;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.fetchProducts(
        query: q,
        phoneTypes: phoneTypes,
      );
      if (_disposed || id != _requestId) return;
      _results = (data['items'] ?? const []) as List;
      // A new query is a new set of phones, and a brand filter held over from
      // the last one silently returns nothing.
      _filters = const SearchFilters.empty();
      _loading = false;
      notifyListeners();
    } catch (e) {
      if (_disposed || id != _requestId) return;
      _error = e;
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> submit(String rawQuery) async {
    final q = rawQuery.trim();
    if (q.isEmpty) return;
    controller.text = q;
    controller.selection = TextSelection.collapsed(offset: q.length);
    _timer?.cancel();
    _search(q);
    await _repository.recordSearch(q);
    await _loadRecent();
  }

  Future<void> retry() async {
    final q = query;
    if (q.isNotEmpty) await _search(q);
  }

  void clearSearch() {
    controller.clear();
    onChanged('');
  }

  Future<void> clearHistory() async {
    await _repository.clearRecentSearches();
    if (_disposed) return;
    _recent = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    controller.dispose();
    super.dispose();
  }
}
