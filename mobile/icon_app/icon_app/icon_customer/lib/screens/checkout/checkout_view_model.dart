import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/payment_repository.dart';
import '../../repositories/shop_repository.dart';
import '../../state/auth_state.dart';
import '../../state/cart_state.dart';

/// Manages delivery address form state, payment method selection, and order submission.
class CheckoutViewModel extends ChangeNotifier {
  final ShopRepository _repository;
  final PaymentRepository _payments;
  final CartState _cart;
  final AuthState _auth;

  late final TextEditingController streetController;
  late final TextEditingController street2Controller;
  late final TextEditingController cityController;
  late final TextEditingController zipController;

  String _paymentMethod = 'online';
  bool _busy = false;
  bool _disposed = false;

  CheckoutViewModel(
    this._cart,
    this._auth, {
    ShopRepository? repository,
    PaymentRepository? payments,
  }) : _repository = repository ?? resolve<ShopRepository>(),
       _payments = payments ?? resolve<PaymentRepository>() {
    final u = _auth.user ?? {};
    String str(String key) => (u[key] is String) ? u[key] as String : '';
    streetController = TextEditingController(text: str('street'));
    street2Controller = TextEditingController(text: str('street2'));
    cityController = TextEditingController(text: str('city'));
    zipController = TextEditingController(text: str('zip'));
  }

  String get paymentMethod => _paymentMethod;
  bool get busy => _busy;

  void setPaymentMethod(String method) {
    if (_paymentMethod == method) return;
    _paymentMethod = method;
    notifyListeners();
  }

  Future<
    ({Map<String, dynamic>? order, int count, double total, Object? error})
  >
  placeOrder() async {
    final placedCount = _cart.count;
    final placedTotal = _cart.netTotal;
    final exchange = _cart.exchange;
    _busy = true;
    notifyListeners();
    try {
      final body = <String, dynamic>{
        'lines': _cart.items
            .map((i) => {'product_id': i.productId, 'qty': i.qty})
            .toList(),
        'payment_method': _paymentMethod,
        'street': streetController.text,
        'street2': street2Controller.text,
        'city': cityController.text,
        'zip': zipController.text,
      };
      if (exchange != null) {
        body['exchange'] = {
          'variant_id': exchange.variantId,
          'option_ids': exchange.optionIds,
        };
      }
      final order = await _repository.placeOrder(body);
      _cart.clear();
      return (
        order: order,
        count: placedCount,
        total: placedTotal,
        error: null,
      );
    } catch (e) {
      return (order: null, count: placedCount, total: placedTotal, error: e);
    } finally {
      if (!_disposed) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  /// Opens Razorpay's sheet for an order that has just been placed.
  ///
  /// The order exists either way: a sheet the buyer closes leaves it waiting
  /// for payment rather than throwing the basket away.
  Future<OrderPaymentResult> payForOrder(int orderId) async {
    _busy = true;
    notifyListeners();
    try {
      return await _payments.payForOrder(orderId);
    } finally {
      if (!_disposed) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    streetController.dispose();
    street2Controller.dispose();
    cityController.dispose();
    zipController.dispose();
    super.dispose();
  }
}
