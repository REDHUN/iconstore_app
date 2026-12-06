import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/shop_repository.dart';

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
  final TextEditingController controller = TextEditingController();

  Timer? _timer;
  int _requestId = 0;

  List<dynamic>? _results;
  bool _loading = false;
  Object? _error;
  List<String> _recent = const [];
  bool _disposed = false;

  SearchViewModel({String? initialQuery, ShopRepository? repository})
    : _repository = repository ?? resolve<ShopRepository>() {
    _loadRecent();
    final initial = initialQuery?.trim() ?? '';
    if (initial.isNotEmpty) {
      controller.text = initial;
      _search(initial);
    }
  }

  List<dynamic>? get results => _results;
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
      final data = await _repository.fetchProducts(query: q);
      if (_disposed || id != _requestId) return;
      _results = (data['items'] ?? const []) as List;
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

  void retry() {
    final q = query;
    if (q.isNotEmpty) _search(q);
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

  Future<void> recordProductVisit(Map<String, dynamic> product) async {
    await _repository.recordRecentProduct(product);
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    controller.dispose();
    super.dispose();
  }
}
