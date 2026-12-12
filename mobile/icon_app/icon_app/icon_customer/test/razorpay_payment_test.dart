import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/repositories/payment_repository.dart';
import 'package:icon_customer/services/api_service.dart';
import 'package:icon_customer/services/razorpay_checkout.dart';
import 'package:icon_customer/services/shop_service.dart';

/// A shop service that answers from memory and records what it was asked.
class _FakeShopService extends ShopService {
  final Map<String, dynamic> setup;
  final Object? verifyError;
  final List<Map<String, dynamic>> calls = [];

  _FakeShopService({
    this.setup = const {
      'key_id': 'rzp_test_key',
      'razorpay_order_id': 'order_ABC',
      'amount': 2019900,
      'currency': 'INR',
      'name': 'iCON Store',
      'description': 'S00042',
      'prefill': {'name': 'Asha', 'email': '', 'contact': '9876543210'},
    },
    this.verifyError,
  }) : super(ApiService());

  @override
  Future<Map<String, dynamic>> createRazorpayOrder(int orderId) async {
    calls.add({'call': 'create', 'order_id': orderId});
    return Map<String, dynamic>.from(setup);
  }

  @override
  Future<Map<String, dynamic>> verifyRazorpayPayment(
    int orderId, {
    required String razorpayOrderId,
    required String paymentId,
    required String signature,
  }) async {
    calls.add({
      'call': 'verify',
      'order_id': orderId,
      'razorpay_order_id': razorpayOrderId,
      'payment_id': paymentId,
      'signature': signature,
    });
    if (verifyError != null) throw verifyError!;
    return {'id': orderId, 'state': 'sale', 'payment_status': 'paid'};
  }

  @override
  Future<Map<String, dynamic>> cancelRazorpayPayment(
    int orderId, {
    required String razorpayOrderId,
    String? reason,
  }) async {
    calls.add({
      'call': 'cancel',
      'order_id': orderId,
      'razorpay_order_id': razorpayOrderId,
      'reason': reason,
    });
    return {'id': orderId, 'state': 'draft'};
  }
}

/// The sheet, without the platform channel: it hands back whatever the test
/// says the buyer did.
class _FakeCheckout extends RazorpayCheckout {
  final RazorpaySheetResult result;
  final List<RazorpayCheckoutRequest> opened = [];

  _FakeCheckout(this.result);

  @override
  Future<RazorpaySheetResult> open(RazorpayCheckoutRequest request) async {
    opened.add(request);
    return result;
  }
}

void main() {
  test('a paid sheet is verified on the server before it counts', () async {
    final service = _FakeShopService();
    final checkout = _FakeCheckout(
      const RazorpaySheetPaid(
        paymentId: 'pay_123',
        razorpayOrderId: 'order_ABC',
        signature: 'sig_xyz',
      ),
    );

    final result = await PaymentRepository(service, checkout).payForOrder(42);

    expect(result, isA<OrderPaymentPaid>());
    expect((result as OrderPaymentPaid).order['payment_status'], 'paid');
    expect(result.paymentId, 'pay_123');
    // The server's word, not the sheet's, is what confirmed the order.
    expect(service.calls.map((c) => c['call']), ['create', 'verify']);
    expect(service.calls.last['signature'], 'sig_xyz');
  });

  test('the sheet is opened with the amount the server set, in paise', () async {
    final checkout = _FakeCheckout(
      const RazorpaySheetPaid(
        paymentId: 'pay_123',
        razorpayOrderId: 'order_ABC',
        signature: 'sig_xyz',
      ),
    );

    await PaymentRepository(_FakeShopService(), checkout).payForOrder(42);

    final options = checkout.opened.single.toOptions();
    expect(options['key'], 'rzp_test_key');
    expect(options['order_id'], 'order_ABC');
    expect(options['amount'], 2019900);
    expect(options['currency'], 'INR');
    // An empty email is left out rather than sent as a blank Razorpay rejects.
    expect((options['prefill'] as Map).containsKey('email'), isFalse);
    expect((options['prefill'] as Map)['contact'], '9876543210');
  });

  test(
    'a dismissed sheet leaves the order payable and closes the attempt',
    () async {
      final service = _FakeShopService();
      final checkout = _FakeCheckout(
        const RazorpaySheetFailed(code: 2, message: 'Payment cancelled.'),
      );

      final result = await PaymentRepository(service, checkout).payForOrder(42);

      expect(result, isA<OrderPaymentStopped>());
      expect((result as OrderPaymentStopped).dismissed, isTrue);
      expect(result.message, 'Payment cancelled.');
      // Give the fire-and-forget cancel a turn of the loop to land.
      await Future<void>.delayed(Duration.zero);
      expect(service.calls.map((c) => c['call']), ['create', 'cancel']);
    },
  );

  test(
    'an unverifiable payment is reported as a failure, not a success',
    () async {
      final service = _FakeShopService(
        verifyError: StateError('We could not verify that payment.'),
      );
      final checkout = _FakeCheckout(
        const RazorpaySheetPaid(
          paymentId: 'pay_123',
          razorpayOrderId: 'order_ABC',
          signature: 'tampered',
        ),
      );

      final result = await PaymentRepository(service, checkout).payForOrder(42);

      expect(result, isA<OrderPaymentFailed>());
    },
  );

  test('a gateway with no key configured never opens the sheet', () async {
    final service = _FakeShopService(setup: const {});
    final checkout = _FakeCheckout(
      const RazorpaySheetFailed(message: 'unused'),
    );

    final result = await PaymentRepository(service, checkout).payForOrder(42);

    expect(result, isA<OrderPaymentFailed>());
    expect(checkout.opened, isEmpty);
  });
}
