import 'package:flutter/foundation.dart';

import '../../common/latest_answer.dart';
import '../../core/di/service_locator.dart';
import '../../repositories/account_repository.dart';

/// Loads and manages cancellation of a single customer repair booking.
class RepairDetailViewModel extends ChangeNotifier with LatestAnswer {
  final int id;
  final AccountRepository _repository;

  bool _loading = true;
  bool _cancelling = false;
  Object? _error;
  Map<String, dynamic>? _booking;
  bool _disposed = false;

  RepairDetailViewModel({required this.id, AccountRepository? repository})
    : _repository = repository ?? resolve<AccountRepository>();

  bool get loading => _loading;
  bool get cancelling => _cancelling;
  Object? get error => _error;
  Map<String, dynamic>? get booking => _booking;

  Future<void> load() async {
    final question = ask();
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.fetchRepairBooking(id);
      if (_disposed) return;
      if (take(question)) _booking = data;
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

  /// Loads it again without a word: what is shown stays until the new data is
  /// there, and a failure changes nothing.
  Future<void> refresh() async {
    final question = ask();
    try {
      final data = await _repository.fetchRepairBooking(id);
      if (_disposed || !take(question)) return;
      _booking = data;
      _error = null;
      notifyListeners();
    } catch (_) {
      // The page keeps what it has.
    }
  }

  Future<({bool success, Object? error})> cancel() async {
    _cancelling = true;
    notifyListeners();
    try {
      await _repository.cancelRepairBooking(id);
      await load();
      return (success: true, error: null);
    } catch (e) {
      return (success: false, error: e);
    } finally {
      if (!_disposed) {
        _cancelling = false;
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
