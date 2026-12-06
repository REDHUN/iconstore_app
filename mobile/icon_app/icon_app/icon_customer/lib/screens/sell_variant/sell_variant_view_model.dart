import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/sell_repository.dart';

/// Loads device model variants and maximum buyback price options.
class SellVariantViewModel extends ChangeNotifier {
  final int modelId;
  final SellRepository _repository;

  bool _loading = true;
  Object? _error;
  Map<String, dynamic>? _model;
  bool _disposed = false;

  SellVariantViewModel({required this.modelId, SellRepository? repository})
    : _repository = repository ?? resolve<SellRepository>();

  bool get loading => _loading;
  Object? get error => _error;
  Map<String, dynamic>? get model => _model;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.fetchModelDetail(modelId);
      if (_disposed) return;
      _model = result;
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
