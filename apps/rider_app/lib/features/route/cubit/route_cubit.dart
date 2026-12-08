import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:shared/shared.dart';

import '../../../core/db/rider_db.dart';
import '../../../core/device_clock.dart';
import '../../../core/server_clock.dart';
import '../../shift/cubit/shift_cubit.dart';
import '../data/stop_view.dart';

/// Delivery window, judged by anchor-adjusted SERVER time (never the phone clock).
enum WindowState { open, closed, unknown }

class RouteState {
  const RouteState({this.views = const [], this.shift = const ShiftState(), this.window = WindowState.open});

  final List<StopView> views;
  final ShiftState shift;
  final WindowState window;

  /// Non-null disables the Delivered button.
  String? get lockoutMessage => window == WindowState.closed && shift.shift != null
      ? 'Delivery window closed at ${formatHHmm(shift.shift!.lockout)}. Delivered can no longer be marked — call the hub.'
      : null;

  int get done => views.where((v) => v.status != 'scheduled').length;
}

/// Route screen: cached stops (from ShiftCubit) merged with local taps.
class RouteCubit extends Cubit<RouteState> {
  RouteCubit({required ShiftCubit shift, required RiderDb db, required DeviceClock clock})
    : _clock = clock,
      super(RouteState(shift: shift.state)) {
    _shift = shift.state;
    _subs.addAll([
      shift.stream.listen((s) {
        _shift = s;
        _checkWindow(); // a new anchor may change the answer
      }),
      db.watchEvents().listen((e) {
        _events = e;
        _emit();
      }),
    ]);
    // The window can close while the screen is open: re-check every 15 s.
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) => _checkWindow());
    _checkWindow();
  }

  final DeviceClock _clock;
  Timer? _ticker;
  WindowState _window = WindowState.open;
  final List<StreamSubscription<dynamic>> _subs = [];
  late ShiftState _shift;
  List<PendingEvent> _events = const [];

  Future<void> _checkWindow() async {
    final anchor = _shift.anchor;
    final shift = _shift.shift;
    if (anchor == null || shift == null) return;
    final past = isPastLockout(anchor: anchor, now: await _clock.read(), lockout: shift.lockout);
    // null = rebooted since the anchor: we can't tell the time offline. Don't
    // block the rider; the server decides (late taps go to admin review).
    _window = switch (past) {
      true => WindowState.closed,
      false => WindowState.open,
      null => WindowState.unknown,
    };
    _emit();
  }

  void _emit() {
    if (isClosed) return;
    emit(RouteState(views: buildStopViews(_shift.stops, _events), shift: _shift, window: _window));
  }

  @override
  Future<void> close() async {
    _ticker?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
