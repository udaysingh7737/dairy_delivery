import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';

class PlanState {
  const PlanState({this.subscription, this.loaded = false, this.products = const {}, this.cutoff = '20:00', this.busy = false, this.error});

  final Subscription? subscription;
  final bool loaded;
  final Map<String, Product> products;
  final String cutoff;
  final bool busy;
  final String? error;

  Product? get product => subscription == null ? null : products[subscription!.productId];

  PlanState copyWith({
    Subscription? subscription,
    bool? loaded,
    Map<String, Product>? products,
    String? cutoff,
    bool? busy,
    String? error,
  }) => PlanState(
    subscription: subscription ?? this.subscription,
    loaded: loaded ?? this.loaded,
    products: products ?? this.products,
    cutoff: cutoff ?? this.cutoff,
    busy: busy ?? this.busy,
    error: error,
  );
}

/// One subscription and the four changes a customer can make to it.
/// Every change is a callable; the server applies the cutoff rule and
/// answers with the date the change really starts (effectiveFrom).
class PlanCubit extends Cubit<PlanState> {
  PlanCubit(this._repo, this._functions, this.subscriptionId, {IstClock clock = const IstClock()})
    : _clock = clock,
      super(const PlanState()) {
    _subs.addAll([
      _repo.subscription(subscriptionId).listen((s) => emit(state.copyWith(subscription: s, loaded: true)), onError: _onError),
      _repo.products().listen((p) => emit(state.copyWith(products: p)), onError: _onError),
      _repo.settings().listen((s) => emit(state.copyWith(cutoff: s.cutoff)), onError: _onError),
    ]);
  }

  final CustomerRepository _repo;
  final FunctionsClient _functions;
  final IstClock _clock;
  final String subscriptionId;
  final List<StreamSubscription<dynamic>> _subs = [];

  void _onError(Object e) => emit(state.copyWith(loaded: true, error: friendlyError(e)));

  String get tomorrow => _clock.tomorrow();
  String get firstEditableDate => _clock.firstEditableDate(state.cutoff);

  Future<EffectiveResult?> skip(String date) => _run(() => _functions.skipDate(subscriptionId: subscriptionId, date: date));

  Future<EffectiveResult?> pause(String from, String to) =>
      _run(() => _functions.pause(subscriptionId: subscriptionId, from: from, to: to));

  /// "Change quantity" means from tomorrow. We send that date so that after
  /// cutoff the server moves it and says so (moved = true).
  Future<EffectiveResult?> changeQty(int qty) => _run(() => _functions.changeQty(subscriptionId: subscriptionId, qty: qty, from: tomorrow));

  /// Cancel also means "from tomorrow"; the server picks the first editable
  /// day itself, so a later date than tomorrow means the cutoff moved it.
  Future<EffectiveResult?> cancel() => _run(() async {
    final r = await _functions.cancelSubscription(subscriptionId: subscriptionId);
    return EffectiveResult(effectiveFrom: r.effectiveFrom, moved: r.moved || r.effectiveFrom != tomorrow);
  });

  Future<EffectiveResult?> _run(Future<EffectiveResult> Function() call) async {
    if (state.busy) return null;
    emit(state.copyWith(busy: true));
    try {
      final result = await call();
      emit(state.copyWith(busy: false));
      return result;
    } catch (e) {
      emit(state.copyWith(busy: false, error: friendlyError(e)));
      return null;
    }
  }

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
