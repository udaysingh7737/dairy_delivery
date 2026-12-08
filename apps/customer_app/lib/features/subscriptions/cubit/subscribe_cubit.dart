import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';
import '../data/intro_preview.dart';

/// The "new subscription" form: product, qty, frequency, start date.
class SubscribeState {
  const SubscribeState({
    this.loading = true,
    this.error,
    this.products = const [],
    this.offers = const [],
    this.hasAnySubscription = false,
    this.cutoff = '20:00',
    this.productId,
    this.qty = 1,
    this.freqType = 'daily',
    this.days = const {},
    this.startDate = '',
    this.firstStartDate = '',
    this.submitting = false,
  });

  final bool loading;
  final String? error;
  final List<Product> products;
  final List<Offer> offers;
  final bool hasAnySubscription;
  final String cutoff;
  final String? productId;
  final int qty;
  final String freqType; // daily | alternate | weekdays
  final Set<int> days; // 1 = Mon … 7 = Sun, only for weekdays
  final String startDate;
  final String firstStartDate;
  final bool submitting;

  Product? get product => products.where((p) => p.id == productId).firstOrNull;

  bool get canSubmit => product != null && !submitting && (freqType != 'weekdays' || days.isNotEmpty);

  IntroPreview? get intro => product == null
      ? null
      : introPreview(offers: offers, hasAnySubscription: hasAnySubscription, product: product!, qty: qty, today: const IstClock().today());

  SubscribeState copyWith({
    bool? loading,
    String? error,
    List<Product>? products,
    List<Offer>? offers,
    bool? hasAnySubscription,
    String? cutoff,
    String? productId,
    int? qty,
    String? freqType,
    Set<int>? days,
    String? startDate,
    String? firstStartDate,
    bool? submitting,
  }) => SubscribeState(
    loading: loading ?? this.loading,
    error: error, // errors are one-shot: cleared by any other change
    products: products ?? this.products,
    offers: offers ?? this.offers,
    hasAnySubscription: hasAnySubscription ?? this.hasAnySubscription,
    cutoff: cutoff ?? this.cutoff,
    productId: productId ?? this.productId,
    qty: qty ?? this.qty,
    freqType: freqType ?? this.freqType,
    days: days ?? this.days,
    startDate: startDate ?? this.startDate,
    firstStartDate: firstStartDate ?? this.firstStartDate,
    submitting: submitting ?? this.submitting,
  );
}

class SubscribeCubit extends Cubit<SubscribeState> {
  SubscribeCubit(this._repo, this._functions, {String? productId, IstClock clock = const IstClock()})
    : _clock = clock,
      super(SubscribeState(productId: productId)) {
    load();
  }

  final CustomerRepository _repo;
  final FunctionsClient _functions;
  final IstClock _clock;

  /// One-time reads: a form doesn't need live updates.
  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final results = await Future.wait([
        _repo.products().first,
        _repo.offers().first,
        _repo.subscriptions().first,
        _repo.settings().first,
      ]);
      final products = (results[0] as Map<String, Product>).values.where((p) => p.active).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      final settings = results[3] as OpsSettings;
      // Earliest start the server will accept without moving it (cutoff rule).
      final first = _clock.firstEditableDate(settings.cutoff);
      final selected = products.any((p) => p.id == state.productId) ? state.productId : products.firstOrNull?.id;
      emit(
        state.copyWith(
          loading: false,
          products: products,
          offers: results[1] as List<Offer>,
          hasAnySubscription: (results[2] as List<Subscription>).isNotEmpty,
          cutoff: settings.cutoff,
          productId: selected,
          firstStartDate: first,
          startDate: first,
        ),
      );
    } catch (e) {
      emit(state.copyWith(loading: false, error: friendlyError(e)));
    }
  }

  void selectProduct(String id) => emit(state.copyWith(productId: id));
  void setQty(int qty) => emit(state.copyWith(qty: qty.clamp(1, 10)));
  void setFreq(String type) => emit(state.copyWith(freqType: type));
  void toggleDay(int day) {
    final days = {...state.days};
    days.contains(day) ? days.remove(day) : days.add(day);
    emit(state.copyWith(days: days));
  }

  void setStartDate(String date) => emit(state.copyWith(startDate: date));

  /// Returns the server's answer, or null if it failed (error is in state).
  Future<CreatedSubscription?> submit() async {
    if (!state.canSubmit) return null;
    emit(state.copyWith(submitting: true));
    try {
      final created = await _functions.createSubscription(
        productId: state.productId!,
        qty: state.qty,
        freqType: state.freqType,
        days: state.freqType == 'weekdays' ? (state.days.toList()..sort()) : const [],
        startDate: state.startDate,
      );
      emit(state.copyWith(submitting: false));
      return created;
    } catch (e) {
      emit(state.copyWith(submitting: false, error: friendlyError(e)));
      return null;
    }
  }
}
