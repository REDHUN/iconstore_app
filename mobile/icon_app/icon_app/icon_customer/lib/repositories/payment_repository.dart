import 'dart:async';

import '../services/razorpay_checkout.dart';
import '../services/shop_service.dart';

/// How a payment attempt ended.
sealed class OrderPaymentResult {
  const OrderPaymentResult();
}

/// Paid, and the server has verified the signature and confirmed the order.
/// [order] is the order as it now stands, straight from the server.
class OrderPaymentPaid extends OrderPaymentResult {
  final Map<String, dynamic> order;
  final String paymentId;

  const OrderPaymentPaid(this.order, {required this.paymentId});
}

/// The sheet closed without a payment. The order survives, unpaid, and can
/// be paid again from the order screen.
class OrderPaymentStopped extends OrderPaymentResult {
  final String message;

  /// True when the buyer closed the sheet themselves.
  final bool dismissed;

  const OrderPaymentStopped({required this.message, required this.dismissed});
}

/// The gateway could not be opened, or the payment could not be verified.
class OrderPaymentFailed extends OrderPaymentResult {
  final Object error;

  const OrderPaymentFailed(this.error);
}

/// Pays for a placed order through Razorpay, inside the app.
///
/// Three steps, and the middle one is the only one the buyer sees: the server
/// opens a Razorpay order, the native sheet collects the money, and the
/// server verifies the signature before the sale order is confirmed. The app
/// never decides that a payment succeeded.
class PaymentRepository {
  final ShopService _service;
  final RazorpayCheckout _checkout;

  PaymentRepository(this._service, this._checkout);

  Future<OrderPaymentResult> payForOrder(int orderId) async {
    final RazorpayCheckoutRequest request;
    try {
      request = RazorpayCheckoutRequest.fromJson(
        await _service.createRazorpayOrder(orderId),
      );
    } catch (e) {
      return OrderPaymentFailed(e);
    }
    if (request.keyId.isEmpty ||
        request.razorpayOrderId.isEmpty ||
        request.amountMinor <= 0) {
      return const OrderPaymentFailed(
        'Online payment is not available right now. '
        'You can pay cash on delivery instead.',
      );
    }

    final outcome = await _checkout.open(request);
    switch (outcome) {
      case RazorpaySheetPaid(
        :final paymentId,
        :final razorpayOrderId,
        :final signature,
      ):
        try {
          final order = await _service.verifyRazorpayPayment(
            orderId,
            razorpayOrderId: razorpayOrderId,
            paymentId: paymentId,
            signature: signature,
          );
          return OrderPaymentPaid(order, paymentId: paymentId);
        } catch (e) {
          return OrderPaymentFailed(e);
        }
      case RazorpaySheetFailed(:final message, :final dismissed):
        // Closing the pending transaction is housekeeping: the buyer is
        // already looking at the next screen, and the order is payable
        // again whether or not this call lands.
        unawaited(
          _service
              .cancelRazorpayPayment(
                orderId,
                razorpayOrderId: request.razorpayOrderId,
                reason: message,
              )
              .catchError((_) => <String, dynamic>{}),
        );
        return OrderPaymentStopped(message: message, dismissed: dismissed);
    }
  }
}
