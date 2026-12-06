import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/account_repository.dart';

/// Loads public iCON retail store locations.
class StoresViewModel extends ChangeNotifier {
  final AccountRepository _repository;

  bool _loading = true;
  Object? _error;
  List<dynamic> _stores = const [];
  bool _disposed = false;

  StoresViewModel({AccountRepository? repository})
    : _repository = repository ?? resolve<AccountRepository>();

  bool get loading => _loading;
  Object? get error => _error;
  List<dynamic> get stores => _stores;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.fetchStores();
      if (_disposed) return;
      _stores = result;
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
