import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';
import '../data/low_balance.dart';

/// Everything the home screen shows. Fields are null until their first
/// Realtime update arrives.
class HomeState {
  const HomeState({
    required this.tomorrow,
    this.user,
    this.wallet,
    this.streak,
    this.subscriptions,
    this.products,
    this.settings,
    this.tomorrowOrder,
    this.orderLoaded = false,
    this.pastCutoff = false,
    this.error,
  });

  final String tomorrow;
  final AppUser? user;
  final Wallet? wallet;
  final Streak? streak;
  final List<Subscription>? subscriptions;
  final Map<String, Product>? products;
  final OpsSettings? settings;
  final Order? tomorrowOrder;
  final bool orderLoaded;
  final bool pastCutoff;
  final String? error;

  bool get isLoading => wallet == null || streak == null || subscriptions == null || products == null || settings == null || !orderLoaded;

  List<Subscription> get activeSubscriptions => (subscriptions ?? []).where((s) => s.isActive).toList();

  int get dailyCostPaise => averageDailyCostPaise(activeSubscriptions, products ?? const {}, tomorrow);

  bool get lowBalance =>
      isLowBalance(balancePaise: wallet?.balancePaise ?? 0, dailyCostPaise: dailyCostPaise, days: settings?.lowBalanceDays ?? 2);

  /// Locked once the server marked it, or once it's past cutoff (the tick
  /// that sets `locked` runs every 5 min, so we don't wait for it to show the lock).
  bool get tomorrowLocked => (tomorrowOrder?.locked ?? false) || pastCutoff;
}

/// Combines live Supabase Realtime streams for the home screen. A 30-second timer
/// re-checks the IST clock so the lock appears at cutoff and "tomorrow"
/// rolls over at midnight without restarting the app.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repo, this._functions, {IstClock clock = const IstClock()})
    : _clock = clock,
      super(HomeState(tomorrow: clock.tomorrow())) {
    _start();
  }

  final CustomerRepository _repo;
  final FunctionsClient _functions;
  final IstClock _clock;
  final List<StreamSubscription<dynamic>> _subs = [];
  StreamSubscription<Order?>? _orderSub;
  Timer? _timer;

  AppUser? _user;
  Wallet? _wallet;
  Streak? _streak;
  List<Subscription>? _subscriptions;
  Map<String, Product>? _products;
  OpsSettings? _settings;
  Order? _order;
  bool _orderLoaded = false;
  String? _error;
  late String _tomorrow = _clock.tomorrow();

  void _start() {
    _error = null;
    _subs.addAll([
      _repo.user().listen((v) => _set(() => _user = v), onError: _onError),
      _repo.wallet().listen((v) => _set(() => _wallet = v), onError: _onError),
      _repo.streak().listen((v) => _set(() => _streak = v), onError: _onError),
      _repo.subscriptions().listen((v) => _set(() => _subscriptions = v), onError: _onError),
      _repo.products().listen((v) => _set(() => _products = v), onError: _onError),
      _repo.settings().listen((v) => _set(() => _settings = v), onError: _onError),
    ]);
    _watchOrder();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _onClock());
  }

  void _watchOrder() {
    _orderSub?.cancel();
    _orderLoaded = false;
    _orderSub = _repo
        .orderOn(_tomorrow)
        .listen(
          (v) => _set(() {
            _order = v;
            _orderLoaded = true;
          }),
          onError: _onError,
        );
  }

  void _onClock() {
    final tomorrow = _clock.tomorrow();
    if (tomorrow != _tomorrow) {
      _tomorrow = tomorrow;
      _watchOrder();
    }
    _emit();
  }

  void _onError(Object e) => _set(() => _error = friendlyError(e));

  void _set(void Function() change) {
    change();
    _emit();
  }

  void _emit() {
    if (isClosed) return;
    emit(
      HomeState(
        tomorrow: _tomorrow,
        user: _user,
        wallet: _wallet,
        streak: _streak,
        subscriptions: _subscriptions,
        products: _products,
        settings: _settings,
        tomorrowOrder: _order,
        orderLoaded: _orderLoaded,
        pastCutoff: _clock.isPastCutoff(_settings?.cutoff ?? const OpsSettings().cutoff),
        error: _error,
      ),
    );
  }

  /// Skips tomorrow for every plan that is part of tomorrow's order.
  /// Only those plans: skipping a plan with no delivery tomorrow would make
  /// the server move the skip to that plan's next delivery day instead.
  /// Returns the server's first answer (all plans share the same cutoff rule).
  Future<EffectiveResult?> skipTomorrow() async {
    final order = state.tomorrowOrder;
    if (order == null) return null;
    final productIds = order.items.where((i) => i.source == 'sub').map((i) => i.productId).toSet();
    final subs = state.activeSubscriptions.where((s) => productIds.contains(s.productId));
    EffectiveResult? first;
    for (final sub in subs) {
      final r = await _functions.skipDate(subscriptionId: sub.id, date: order.date);
      first ??= r;
    }
    return first;
  }

  Future<void> _stop() async {
    _timer?.cancel();
    await _orderSub?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }

  Future<void> retry() async {
    await _stop();
    _start();
    _emit();
  }

  @override
  Future<void> close() async {
    await _stop();
    return super.close();
  }
}
