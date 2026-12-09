import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';
import '../data/razorpay_gateway.dart';
import '../data/recharge_bonus.dart';

/// Recharge amounts offered as chips (paise).
const rechargeAmounts = [50000, 100000, 200000];

/// Key id used when no real Razorpay test keys are configured.
const _dummyKeyId = 'rzp_test_dummy';

/// MID used when no real Paytm merchant key is configured (must match
/// supabase/functions/_shared/services/paytm.ts's DUMMY_MID).
const _dummyMid = 'PAYTM_DEMO_MID';

enum RechargeGateway { razorpay, paytm }

class WalletState {
  const WalletState({
    this.wallet,
    this.txns,
    this.offers = const [],
    this.redemptions = const {},
    this.isNewCustomer = false,
    this.selectedPaise = 100000,
    this.gateway = RechargeGateway.razorpay,
    this.busy = false,
    this.error,
    this.message,
  });

  final Wallet? wallet;
  final List<WalletTxn>? txns;
  final List<Offer> offers;
  final Map<String, int> redemptions;
  final bool isNewCustomer;
  final int selectedPaise;
  final RechargeGateway gateway;
  final bool busy;
  final String? error; // loading error (full-screen)
  final String? message; // one-shot result / payment error (snack or dialog)

  bool get isLoading => (wallet == null || txns == null) && error == null;

  BonusPreview? bonusFor(int amountPaise) => rechargeBonus(
    offers: offers,
    amountPaise: amountPaise,
    today: const IstClock().today(),
    redemptions: redemptions,
    isNewCustomer: isNewCustomer,
  );

  WalletState copyWith({
    Wallet? wallet,
    List<WalletTxn>? txns,
    List<Offer>? offers,
    Map<String, int>? redemptions,
    bool? isNewCustomer,
    int? selectedPaise,
    RechargeGateway? gateway,
    bool? busy,
    String? error,
    String? message,
  }) => WalletState(
    wallet: wallet ?? this.wallet,
    txns: txns ?? this.txns,
    offers: offers ?? this.offers,
    redemptions: redemptions ?? this.redemptions,
    isNewCustomer: isNewCustomer ?? this.isNewCustomer,
    selectedPaise: selectedPaise ?? this.selectedPaise,
    gateway: gateway ?? this.gateway,
    busy: busy ?? this.busy,
    error: error ?? this.error,
    message: message,
  );
}

/// Wallet balance, transactions and the recharge flow:
/// createRechargeOrder (server returns bonus + key id) → customer confirms →
/// Razorpay checkout → verifyPayment (server checks the signature and credits).
/// Paytm follows the same shape (createPaytmOrder/verifyPaytmPayment) but,
/// without a merchant key configured, never gets past step 1 today.
class WalletCubit extends Cubit<WalletState> {
  WalletCubit(this._repo, this._functions, {RazorpayGateway? gateway})
    : _gateway = gateway ?? RazorpayGateway(),
      super(const WalletState()) {
    void onError(Object e) => emit(state.copyWith(error: friendlyError(e)));
    _subs.addAll([
      _repo.wallet().listen((w) => emit(state.copyWith(wallet: w)), onError: onError),
      _repo.walletTxns().listen((t) => emit(state.copyWith(txns: t)), onError: onError),
      _repo.offers().listen((o) => emit(state.copyWith(offers: o)), onError: onError),
      _repo.redemptions().listen((r) => emit(state.copyWith(redemptions: r)), onError: onError),
      _repo.subscriptions().listen((s) => emit(state.copyWith(isNewCustomer: s.isEmpty)), onError: onError),
    ]);
  }

  final CustomerRepository _repo;
  final FunctionsClient _functions;
  final RazorpayGateway _gateway;
  final List<StreamSubscription<dynamic>> _subs = [];

  void select(int paise) => emit(state.copyWith(selectedPaise: paise));
  void selectGateway(RechargeGateway gateway) => emit(state.copyWith(gateway: gateway));

  /// Step 1: ask the server for an order on the chosen gateway. Its bonusPaise
  /// is the real bonus, shown to the customer before they pay.
  /// Paytm has no checkout SDK wired up on the client yet, so it only ever
  /// reaches demo mode or a clear "not wired up" message — same as Razorpay
  /// does when its test keys aren't set.
  Future<RechargeOrder?> startRecharge() async {
    if (state.busy) return null;
    emit(state.copyWith(busy: true));
    try {
      if (state.gateway == RechargeGateway.paytm) {
        final order = await _functions.createPaytmOrder(amountPaise: state.selectedPaise);
        emit(
          state.copyWith(
            busy: false,
            message: order.mid == _dummyMid
                ? 'Payments are in demo mode. Add Paytm test keys (supabase secrets set) to take real payments.'
                : "Paytm checkout isn't wired up in this build yet. Switch to Razorpay for now.",
          ),
        );
        return null;
      }
      final order = await _functions.createRechargeOrder(amountPaise: state.selectedPaise);
      if (order.keyId == _dummyKeyId) {
        emit(
          state.copyWith(
            busy: false,
            message: 'Payments are in demo mode. Add Razorpay test keys (supabase secrets set) to take real payments.',
          ),
        );
        return null;
      }
      emit(state.copyWith(busy: false));
      return order;
    } catch (e) {
      emit(state.copyWith(busy: false, message: friendlyError(e)));
      return null;
    }
  }

  /// DEMO: no gateway call at all. The server credits the wallet (and bonus) at once.
  Future<RechargeResult?> demoPay() async {
    if (state.busy) return null;
    emit(state.copyWith(busy: true));
    try {
      final result = await _functions.demoRecharge(amountPaise: state.selectedPaise);
      emit(state.copyWith(busy: false));
      return result;
    } catch (e) {
      emit(state.copyWith(busy: false, message: friendlyError(e)));
      return null;
    }
  }

  /// Steps 2–3: checkout, then server verification. Returns the credit, or null.
  Future<RechargeResult?> pay(RechargeOrder order) async {
    emit(state.copyWith(busy: true));
    try {
      final success = await _gateway.pay({
        'key': order.keyId, // public key id from the server; the secret never reaches the app
        'amount': order.amountPaise,
        'currency': 'INR',
        'order_id': order.rzpOrderId,
        'name': 'Dairy Fresh',
        'description': 'Wallet recharge',
        'prefill': {'contact': _repo.phone},
        // Only UPI and card, as the business asked.
        'config': {
          'display': {
            'blocks': {
              'upi_card': {
                'name': 'Pay with UPI or card',
                'instruments': [
                  {'method': 'upi'},
                  {'method': 'card'},
                ],
              },
            },
            'sequence': ['block.upi_card'],
            'preferences': {'show_default_blocks': false},
          },
        },
      });
      try {
        final result = await _functions.verifyPayment(
          rzpOrderId: success.orderId ?? order.rzpOrderId,
          rzpPaymentId: success.paymentId!,
          signature: success.signature!,
        );
        emit(state.copyWith(busy: false));
        return result;
      } catch (e) {
        // Money was taken; the Razorpay webhook will credit it even if this call failed.
        emit(state.copyWith(busy: false, message: 'Payment received. Your balance will update in a few minutes.'));
        return null;
      }
    } on PaymentCancelled {
      emit(state.copyWith(busy: false, message: 'Payment cancelled.'));
    } catch (e) {
      emit(state.copyWith(busy: false, message: e is PaymentFailed ? e.message : friendlyError(e)));
    }
    return null;
  }

  @override
  Future<void> close() async {
    _gateway.dispose();
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
