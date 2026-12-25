import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/payment_repository.dart';
import '../../repositories/shop_repository.dart';
import '../../state/auth_state.dart';
import '../../state/cart_state.dart';

/// What the checkout prints in its price rows: items, exchange credit, the net
/// to pay, and the traded-in device's name.
typedef CheckoutTotals = (double, double, double, String?);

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
  CheckoutTotals? _placedTotals;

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

  /// The figures the order was submitted with, once it has been submitted.
  ///
  /// The bag is emptied the moment the server accepts the order, and the
  /// checkout is still on screen at that point -- all the way through
  /// Razorpay's sheet for an online order. Reading the live bag there printed
  /// "Order total ₹0" under a button that said "Placing order...". From the
  /// press onwards the screen shows what is actually being charged.
  CheckoutTotals? get placedTotals => _placedTotals;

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
    // Frozen before the request goes out, so the rows never flash the empty
    // bag that _cart.clear() leaves behind on success.
    _placedTotals = (
      _cart.total,
      _cart.exchangeCredit,
      _cart.netTotal,
      exchange?.deviceName,
    );
    notifyListeners();
    try {
      final body = <String, dynamic>{
        'lines': _cart.items
            .map(
              (i) => {
                'product_id': i.productId,
                'qty': i.qty,
                if (i.templateId != null) 'template_id': i.templateId,
              },
            )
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
      body['idempotency_key'] = _cart.checkoutKey(body);
      final order = await _repository.placeOrder(body);
      _cart.clear();
      return (
        order: order,
        count: placedCount,
        total: placedTotal,
        error: null,
      );
    } catch (e) {
      // Nothing was placed and the bag is untouched, so the rows go back to
      // following it.
      _placedTotals = null;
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
