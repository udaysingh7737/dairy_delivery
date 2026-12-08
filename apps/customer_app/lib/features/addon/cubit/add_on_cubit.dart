import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';

/// What the server just confirmed, so the sheet shows the right snackbar then closes.
enum AddOnDone { none, saved, removed }

class AddOnState {
  const AddOnState({
    this.loading = true,
    this.cutoff = '20:00',
    this.pastCutoff = false,
    this.qty = 1,
    this.busy = false,
    this.error,
    this.done = AddOnDone.none,
    this.doneFor,
  });

  final bool loading;
  final String cutoff;
  final bool pastCutoff;
  final int qty;
  final bool busy;
  final String? error;
  final AddOnDone done;
  final String? doneFor; // the date the server confirmed, once done != none

  AddOnState copyWith({
    bool? loading,
    String? cutoff,
    bool? pastCutoff,
    int? qty,
    bool? busy,
    String? error,
    AddOnDone? done,
    String? doneFor,
  }) => AddOnState(
    loading: loading ?? this.loading,
    cutoff: cutoff ?? this.cutoff,
    pastCutoff: pastCutoff ?? this.pastCutoff,
    qty: qty ?? this.qty,
    busy: busy ?? this.busy,
    error: error,
    done: done ?? this.done,
    doneFor: doneFor ?? this.doneFor,
  );
}

/// One-time extra item on TOMORROW's order — added fresh (from the catalogue) or
/// edited/removed (from Home, which already knows it is on tomorrow's order).
/// Unlike a skip, an add-on is not moved to a later day after cutoff — the
/// server rejects it — so the app disables it and explains why.
class AddOnCubit extends Cubit<AddOnState> {
  AddOnCubit(this._repo, this._functions, this.product, {int? initialQty, IstClock clock = const IstClock()})
    : _clock = clock,
      isEdit = initialQty != null,
      super(AddOnState(qty: initialQty ?? 1)) {
    _load();
  }

  final CustomerRepository _repo;
  final FunctionsClient _functions;
  final IstClock _clock;
  final Product product;

  /// True when this sheet opened on a product already in tomorrow's order
  /// (Home's item row), so "Remove" applies and the wording says "edit" not "add".
  final bool isEdit;

  Future<void> _load() async {
    try {
      final settings = await _repo.settings().first;
      emit(state.copyWith(loading: false, cutoff: settings.cutoff, pastCutoff: _clock.isPastCutoff(settings.cutoff)));
    } catch (e) {
      emit(state.copyWith(loading: false, error: friendlyError(e)));
    }
  }

  void setQty(int qty) => emit(state.copyWith(qty: qty.clamp(1, 10)));

  Future<void> submit() async {
    if (state.busy || state.pastCutoff) return;
    emit(state.copyWith(busy: true));
    try {
      final r = await _functions.addOnTomorrow(productId: product.id, qty: state.qty);
      emit(state.copyWith(busy: false, done: AddOnDone.saved, doneFor: r.effectiveFrom));
    } catch (e) {
      // The clock may have passed cutoff while the sheet was open.
      emit(state.copyWith(busy: false, pastCutoff: _clock.isPastCutoff(state.cutoff), error: friendlyError(e)));
    }
  }

  /// qty 0 tells the server to drop this product from tomorrow's add-ons.
  Future<void> remove() async {
    if (state.busy || state.pastCutoff) return;
    emit(state.copyWith(busy: true));
    try {
      final r = await _functions.addOnTomorrow(productId: product.id, qty: 0);
      emit(state.copyWith(busy: false, done: AddOnDone.removed, doneFor: r.effectiveFrom));
    } catch (e) {
      emit(state.copyWith(busy: false, pastCutoff: _clock.isPastCutoff(state.cutoff), error: friendlyError(e)));
    }
  }
}
