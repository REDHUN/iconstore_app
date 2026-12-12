import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/market_repository.dart';
import '../../state/auth_state.dart';

/// Loads listings posted by the current authenticated user.
class MyListingsViewModel extends ChangeNotifier {
  final AuthState _auth;
  final MarketRepository _repository;

  bool _loading = true;
  Object? _error;
  List<dynamic> _items = const [];
  Map<String, dynamic>? _summary;
  String _filter = 'all';
  bool _disposed = false;

  MyListingsViewModel({
    required AuthState authState,
    MarketRepository? repository,
  }) : _auth = authState,
       _repository = repository ?? resolve<MarketRepository>() {
    _auth.addListener(_onAuthChanged);
  }

  bool get loggedIn => _auth.loggedIn;
  bool get loading => _loading;
  Object? get error => _error;
  List<dynamic> get items => _items;
  Map<String, dynamic>? get summary => _summary;
  String get filter => _filter;

  List<dynamic> get filteredItems {
    if (_filter == 'all') return _items;
    return _items.where((raw) {
      final m = raw as Map;
      if (_filter == 'active') return m['state'] == 'active';
      if (_filter == 'sold') return m['state'] == 'sold';
      if (_filter == 'renew') return m['needs_renewal'] == true;
      return true;
    }).toList();
  }

  int countFor(String key) {
    if (key == 'all') return _items.length;
    return _items.where((raw) {
      final m = raw as Map;
      if (key == 'active') return m['state'] == 'active';
      if (key == 'sold') return m['state'] == 'sold';
      if (key == 'renew') return m['needs_renewal'] == true;
      return false;
    }).length;
  }

  void setFilter(String value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  Future<Object?> renewListing(int listingId) async {
    try {
      await _repository.renewListing(listingId);
      await load();
      return null;
    } catch (e) {
      return e;
    }
  }

  Future<Object?> setListingState(int listingId, String state) async {
    try {
      await _repository.updateListingStatus(listingId, state);
      await load();
      return null;
    } catch (e) {
      return e;
    }
  }

  void _onAuthChanged() {
    if (_disposed) return;
    load();
  }

  Future<void> load() async {
    if (!_auth.loggedIn) {
      if (_disposed) return;
      _loading = false;
      _error = null;
      _items = const [];
      _summary = null;
      notifyListeners();
      return;
    }
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.fetchMyListings(),
        _repository.fetchProfileSummary().catchError(
          (_) => <String, dynamic>{},
        ),
      ]);
      if (_disposed) return;
      _items = results[0] as List<dynamic>;
      final summaryMap = results[1] as Map<String, dynamic>;
      _summary = summaryMap.isEmpty ? null : summaryMap;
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
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
