import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/account_repository.dart';

/// Loads and refreshes a single customer store order.
class OrderDetailViewModel extends ChangeNotifier {
  final int id;
  final AccountRepository _repository;

  bool _loading = true;
  Object? _error;
  Map<String, dynamic>? _order;
  bool _disposed = false;

  OrderDetailViewModel({required this.id, AccountRepository? repository})
    : _repository = repository ?? resolve<AccountRepository>();

  bool get loading => _loading;
  Object? get error => _error;
  Map<String, dynamic>? get order => _order;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.fetchOrder(id);
      if (_disposed) return;
      _order = data;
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
