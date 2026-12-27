import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../theme/app_palette.dart';

/// What the buyer is being asked to pay, as Razorpay's sheet wants it.
///
/// Built on the server: the key, the Razorpay order and the amount are all
/// the server's word, never the app's, so a tampered client cannot pay a
/// rupee for a phone.
class RazorpayCheckoutRequest {
  final String keyId;
  final String razorpayOrderId;

  /// In paise — Razorpay counts in the currency's smallest unit.
  final int amountMinor;
  final String currency;
  final String name;
  final String description;
  final String? prefillName;
  final String? prefillEmail;
  final String? prefillContact;

  const RazorpayCheckoutRequest({
    required this.keyId,
    required this.razorpayOrderId,
    required this.amountMinor,
    required this.currency,
    required this.name,
    required this.description,
    this.prefillName,
    this.prefillEmail,
    this.prefillContact,
  });

  factory RazorpayCheckoutRequest.fromJson(Map<String, dynamic> json) {
    final prefill = (json['prefill'] as Map?) ?? const {};
    String? str(Object? v) {
      final s = v?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return RazorpayCheckoutRequest(
      keyId: '${json['key_id'] ?? ''}',
      razorpayOrderId: '${json['razorpay_order_id'] ?? ''}',
      amountMinor: (json['amount'] as num?)?.toInt() ?? 0,
      currency: '${json['currency'] ?? 'INR'}',
      name: '${json['name'] ?? 'iCON Store'}',
      description: '${json['description'] ?? ''}',
      prefillName: str(prefill['name']),
      prefillEmail: str(prefill['email']),
      prefillContact: str(prefill['contact']),
    );
  }

  Map<String, dynamic> toOptions() => {
    'key': keyId,
    'order_id': razorpayOrderId,
    'amount': amountMinor,
    'currency': currency,
    'name': name,
    'description': description,
    'timeout': 300,
    'retry': {'enabled': true, 'max_count': 2},
    'prefill': {
      if (prefillName != null) 'name': prefillName,
      if (prefillEmail != null) 'email': prefillEmail,
      if (prefillContact != null) 'contact': prefillContact,
    },
    // The sheet's accent, taken from the palette rather than written here,
    // so the payment step looks like the rest of the app after a re-brand.
    'theme': {
      'color': AppPalette.hexOf(AppPalette.midnightNavyTangerineLight.actionPrimary),
    },
  };
}

/// What came back out of the sheet. Nothing here is proof of payment on its
/// own: a [RazorpaySheetPaid] still has to be verified by the server.
sealed class RazorpaySheetResult {
  const RazorpaySheetResult();
}

class RazorpaySheetPaid extends RazorpaySheetResult {
  final String paymentId;
  final String razorpayOrderId;
  final String signature;

  const RazorpaySheetPaid({
    required this.paymentId,
    required this.razorpayOrderId,
    required this.signature,
  });
}

class RazorpaySheetFailed extends RazorpaySheetResult {
  final int? code;
  final String message;

  const RazorpaySheetFailed({this.code, required this.message});

  /// The buyer backed out. That is not an error to apologise for, so the
  /// screens say nothing louder than "payment cancelled".
  bool get dismissed => code == Razorpay.PAYMENT_CANCELLED;
}

/// Opens Razorpay's native sheet and waits for its verdict.
///
/// Subclass it in tests: nothing above this class touches the plugin, so a
/// widget test can play out a payment without a platform channel.
class RazorpayCheckout {
  const RazorpayCheckout();

  Future<RazorpaySheetResult> open(RazorpayCheckoutRequest request) {
    final completer = Completer<RazorpaySheetResult>();
    final razorpay = Razorpay();

    void finish(RazorpaySheetResult result) {
      if (completer.isCompleted) return;
      completer.complete(result);
      // The plugin holds its listeners until it is told to let go.
      razorpay.clear();
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      final paymentId = r.paymentId;
      final signature = r.signature;
      if (paymentId == null || signature == null) {
        // An order-less payment comes back unsigned. Ours always carries an
        // order, so this means something we cannot verify.
        finish(
          const RazorpaySheetFailed(
            message: 'The payment could not be confirmed.',
          ),
        );
        return;
      }
      finish(
        RazorpaySheetPaid(
          paymentId: paymentId,
          razorpayOrderId: r.orderId ?? request.razorpayOrderId,
          signature: signature,
        ),
      );
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      finish(
        RazorpaySheetFailed(
          code: r.code,
          message: r.code == Razorpay.PAYMENT_CANCELLED
              ? 'Payment cancelled.'
              : (r.message?.trim().isNotEmpty == true
                    ? r.message!.trim()
                    : 'The payment did not go through.'),
        ),
      );
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse r) {
      // A wallet hand-off leaves the sheet without a result of its own; the
      // order stays awaiting payment until the wallet settles it.
      finish(
        RazorpaySheetFailed(
          message:
              '${r.walletName ?? 'The wallet'} will confirm this payment '
              'separately. Pull down to refresh your order.',
        ),
      );
    });

    try {
      razorpay.open(request.toOptions());
    } catch (e) {
      finish(RazorpaySheetFailed(message: '$e'));
    }
    return completer.future;
  }
}
