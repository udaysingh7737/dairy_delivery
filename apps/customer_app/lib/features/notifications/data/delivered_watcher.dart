import 'dart:async';

import 'package:shared/shared.dart';

import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';
import '../../../core/widgets.dart';

/// Shows "Delivered" while the app is open, the moment today's order turns
/// `delivered` in the database. Complements the push (which the system
/// shows when the app is in the background).
class DeliveredWatcher {
  DeliveredWatcher(this._repo, {IstClock clock = const IstClock()}) : _clock = clock;

  final CustomerRepository _repo;
  final IstClock _clock;
  StreamSubscription<Order?>? _sub;
  Timer? _timer;
  String? _date;
  String? _lastStatus;

  void start() {
    stop();
    _watch();
    // Follow the IST date roll-over without an app restart.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_clock.today() != _date) _watch();
    });
  }

  void _watch() {
    _sub?.cancel();
    _date = _clock.today();
    _lastStatus = null;
    _sub = _repo.orderOn(_date!).listen((order) {
      final status = order?.status;
      // Only a CHANGE to delivered: opening the app after delivery stays quiet.
      if (_lastStatus != null && _lastStatus != OrderStatus.delivered && status == OrderStatus.delivered) {
        showSnack('🥛 Delivered! Your order for today has arrived.');
      }
      _lastStatus = status ?? '';
    }, onError: (_) {});
  }

  void stop() {
    _timer?.cancel();
    _sub?.cancel();
    _sub = null;
  }
}
