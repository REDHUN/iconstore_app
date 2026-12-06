import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/account_repository.dart';

/// Loads and refreshes customer sell requests.
class SellRequestsViewModel extends ChangeNotifier {
  final AccountRepository _repository;

  bool _loading = true;
  Object? _error;
  List<dynamic> _items = const [];
  bool _disposed = false;

  SellRequestsViewModel({AccountRepository? repository})
    : _repository = repository ?? resolve<AccountRepository>();

  bool get loading => _loading;
  Object? get error => _error;
  List<dynamic> get items => _items;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.fetchSellRequests();
      if (_disposed) return;
      _items = result;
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
    super.dispose();
  }
}
