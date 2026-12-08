import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import 'widgets.dart';

/// Loading / error / data for one live Supabase Realtime stream.
class Loadable<T> {
  const Loadable({this.data, this.error});

  final T? data;
  final String? error;

  bool get isLoading => data == null && error == null;
}

/// A Cubit that just mirrors one stream. Used by the simple read-only
/// screens (catalogue, transactions, badges) so each doesn't repeat the
/// same subscribe / error / retry code.
class StreamCubit<T> extends Cubit<Loadable<T>> {
  StreamCubit(this._source) : super(Loadable<T>()) {
    _listen();
  }

  final Stream<T> Function() _source;
  StreamSubscription<T>? _sub;

  void _listen() {
    _sub = _source().listen(
      (data) => emit(Loadable<T>(data: data)),
      onError: (Object e) => emit(Loadable<T>(error: friendlyError(e))),
    );
  }

  Future<void> retry() async {
    await _sub?.cancel();
    emit(Loadable<T>());
    _listen();
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

/// Renders the three states of a [StreamCubit]; [builder] gets the data.
class LoadableBuilder<T> extends StatelessWidget {
  const LoadableBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StreamCubit<T>, Loadable<T>>(
      builder: (context, state) {
        if (state.error != null) {
          return ErrorView(message: state.error!, onRetry: () => context.read<StreamCubit<T>>().retry());
        }
        if (state.isLoading) return const LoadingView();
        return builder(context, state.data as T);
      },
    );
  }
}
