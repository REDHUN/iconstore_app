import 'package:flutter/foundation.dart';

import '../../common/latest_answer.dart';
import '../../core/di/service_locator.dart';
import '../../repositories/account_repository.dart';
import '../../repositories/payment_repository.dart';

/// Loads and refreshes a single customer store order.
class OrderDetailViewModel extends ChangeNotifier with LatestAnswer {
  final int id;
  final AccountRepository _repository;
  final PaymentRepository _payments;

  bool _loading = true;
  bool _paying = false;
  Object? _error;
  Map<String, dynamic>? _order;
  bool _disposed = false;

  OrderDetailViewModel({
    required this.id,
    AccountRepository? repository,
    PaymentRepository? payments,
  }) : _repository = repository ?? resolve<AccountRepository>(),
       _payments = payments ?? resolve<PaymentRepository>();

  bool get loading => _loading;

  /// True while Razorpay's sheet is open, so the button cannot be pressed twice.
  bool get paying => _paying;
  Object? get error => _error;
  Map<String, dynamic>? get order => _order;

  Future<void> load() async {
    final question = ask();
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.fetchOrder(id);
      if (_disposed) return;
      if (take(question)) _order = data;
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
      final data = await _repository.fetchOrder(id);
      if (_disposed || !take(question)) return;
      _order = data;
      _error = null;
      notifyListeners();
    } catch (_) {
      // The page keeps what it has.
    }
  }

  /// Takes payment for this order in the app, and folds the server's verified
  /// answer straight back into the screen so no refresh is needed.
  Future<OrderPaymentResult> pay() async {
    _paying = true;
    notifyListeners();
    try {
      final result = await _payments.payForOrder(id);
      if (result is OrderPaymentPaid && !_disposed) {
        take(ask());
        _order = result.order;
      }
      return result;
    } finally {
      if (!_disposed) {
        _paying = false;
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
