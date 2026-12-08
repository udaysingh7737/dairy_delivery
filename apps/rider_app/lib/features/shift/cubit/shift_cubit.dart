import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../core/db/rider_db.dart';
import '../../../core/device_clock.dart';
import '../../../core/server_clock.dart';
import '../data/shift_repository.dart';

enum ShiftStatus { loading, ready, needsNetwork }

class ShiftState {
  const ShiftState({this.status = ShiftStatus.loading, this.shift, this.anchor, this.stops = const [], this.offline = false, this.error});

  final ShiftStatus status;
  final Shift? shift;
  final SyncAnchor? anchor;
  final List<Stop> stops;

  /// True when the route on screen is the copy saved at shift start (no signal).
  final bool offline;
  final String? error;

  String? get date => shift?.date;
}

/// Today's shift for the whole app: the signed anchor, lockout time and the
/// cached route. Online it refreshes from the server; offline it keeps
/// working from Drift.
class ShiftCubit extends Cubit<ShiftState> {
  ShiftCubit({required RiderDb db, required ShiftRepository repo, required DeviceClock clock})
    : _db = db,
      _repo = repo,
      _clock = clock,
      super(const ShiftState());

  final RiderDb _db;
  final ShiftRepository _repo;
  final DeviceClock _clock;
  StreamSubscription<List<Stop>>? _stopsSub;

  /// Read by the stops listener on every emit, so a later refresh can clear it.
  bool _offline = false;

  /// Called after sign-in and on "Try again".
  Future<void> start() async {
    emit(ShiftState(status: ShiftStatus.loading, shift: state.shift, anchor: state.anchor, stops: state.stops));
    // A tap whose GPS lookup was cut off by an app kill must still be sent.
    await _db.releaseStuckLocating();
    var offline = false;
    String? error;
    try {
      await _repo.startShift();
    } catch (e) {
      offline = true;
      error = friendlyError(e);
    }
    final shift = await _db.currentShift();
    if (shift == null || !await _isForToday(shift)) {
      return emit(ShiftState(status: ShiftStatus.needsNetwork, error: error));
    }
    _watch(shift, offline: offline);
  }

  /// Cached shift is usable offline only if anchor-adjusted server time says
  /// it is still the same IST day (and the phone hasn't rebooted since).
  Future<bool> _isForToday(Shift shift) async {
    final anchor = SyncAnchor.fromMap(jsonDecode(shift.anchorJson) as Map<String, dynamic>);
    final now = serverNowMs(anchor, await _clock.read());
    // Rebooted offline: the anchor can't tell the time any more. Use the
    // phone's date ONLY to decide whether to show the cached route, so the
    // rider can keep working. It never decides money: those taps carry the
    // old bootCount and the server sends late ones to admin review.
    if (now == null) return istDateString(DateTime.now()) == shift.date;
    return istDateString(DateTime.fromMillisecondsSinceEpoch(now)) == shift.date;
  }

  void _watch(Shift shift, {required bool offline}) {
    final anchor = SyncAnchor.fromMap(jsonDecode(shift.anchorJson) as Map<String, dynamic>);
    _offline = offline;
    _stopsSub?.cancel();
    _stopsSub = _db
        .watchStops(shift.date)
        .listen((stops) => emit(ShiftState(status: ShiftStatus.ready, shift: shift, anchor: anchor, stops: stops, offline: _offline)));
  }

  /// Pull-to-refresh / after a sync: newer statuses from the server. Silent when offline.
  Future<void> refresh() async {
    final shift = state.shift;
    final anchor = state.anchor;
    if (shift == null || anchor == null) return;
    // Phone rebooted since the anchor: elapsedRealtime restarted, so the old
    // anchor can't tell the time any more. Get a new one (needs network).
    if (serverNowMs(anchor, await _clock.read()) == null) return start();
    try {
      await _repo.refreshRoute(riderId: shift.riderId, date: shift.date);
      if (_offline) {
        _offline = false;
        emit(ShiftState(status: state.status, shift: shift, anchor: anchor, stops: state.stops));
      }
    } catch (_) {
      // Still offline: keep the cached route.
    }
  }

  @override
  Future<void> close() async {
    await _stopsSub?.cancel();
    return super.close();
  }
}
