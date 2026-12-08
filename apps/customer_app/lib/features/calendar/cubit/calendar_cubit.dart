import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';

class CalendarState {
  const CalendarState({required this.month, this.orders, this.error});

  /// Any day inside the visible month (UTC-flagged calendar date).
  final DateTime month;

  /// date (YYYY-MM-DD) → the customer's order that day. Null while loading.
  final Map<String, Order>? orders;
  final String? error;
}

/// The calendar IS the customer's orders: one order per day, its status is
/// the colour. Loads the visible month plus a week either side (the grid
/// shows days from the neighbouring months).
class CalendarCubit extends Cubit<CalendarState> {
  CalendarCubit(this._repo, {IstClock clock = const IstClock()}) : super(CalendarState(month: parseIsoDate(clock.today()))) {
    _load(state.month);
  }

  final CustomerRepository _repo;
  StreamSubscription<List<Order>>? _sub;

  void showMonth(DateTime focusedDay) {
    if (focusedDay.year == state.month.year && focusedDay.month == state.month.month) return;
    _load(focusedDay);
  }

  void retry() => _load(state.month);

  void _load(DateTime month) {
    _sub?.cancel();
    emit(CalendarState(month: month));
    final first = DateTime.utc(month.year, month.month, 1).subtract(const Duration(days: 7));
    final last = DateTime.utc(month.year, month.month + 1, 0).add(const Duration(days: 7));
    _sub = _repo
        .ordersBetween(isoDate(first), isoDate(last))
        .listen(
          (orders) => emit(CalendarState(month: month, orders: {for (final o in orders) o.date: o})),
          onError: (Object e) => emit(CalendarState(month: month, error: friendlyError(e))),
        );
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
