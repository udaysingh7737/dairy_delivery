import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

class PaymentCancelled implements Exception {}

class PaymentFailed implements Exception {
  PaymentFailed(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Wraps Razorpay's callback API as one Future, so the cubit can write
/// `final success = await gateway.pay(options);`.
class RazorpayGateway {
  RazorpayGateway() {
    _razorpay
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _onError)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  final Razorpay _razorpay = Razorpay();
  Completer<PaymentSuccessResponse>? _pending;

  Future<PaymentSuccessResponse> pay(Map<String, dynamic> options) {
    _pending = Completer<PaymentSuccessResponse>();
    _razorpay.open(options);
    return _pending!.future;
  }

  void _onSuccess(PaymentSuccessResponse r) => _pending?.complete(r);

  void _onError(PaymentFailureResponse r) {
    if (r.code == Razorpay.PAYMENT_CANCELLED) {
      _pending?.completeError(PaymentCancelled());
    } else {
      _pending?.completeError(PaymentFailed(r.message ?? 'Payment failed.'));
    }
  }

  // We only offer UPI and card, so an external wallet is treated as a failure.
  void _onExternalWallet(ExternalWalletResponse r) =>
      _pending?.completeError(PaymentFailed('${r.walletName ?? 'This wallet'} is not supported. Please use UPI or card.'));

  void dispose() => _razorpay.clear();
}
