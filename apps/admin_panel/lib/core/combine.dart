import 'dart:async';

/// Emits [combiner] of the latest value of each stream, once both have emitted.
/// (Tiny stand-in for rxdart's combineLatest, so the dashboard can watch two
/// Realtime streams at once without another package.)
Stream<R> combine2<A, B, R>(Stream<A> a, Stream<B> b, R Function(A, B) combiner) {
  late StreamController<R> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  A? lastA;
  B? lastB;
  var hasA = false, hasB = false;

  void emit() {
    if (hasA && hasB) controller.add(combiner(lastA as A, lastB as B));
  }

  controller = StreamController<R>(
    onListen: () {
      subA = a.listen((v) {
        lastA = v;
        hasA = true;
        emit();
      }, onError: controller.addError);
      subB = b.listen((v) {
        lastB = v;
        hasB = true;
        emit();
      }, onError: controller.addError);
    },
    onCancel: () async {
      await subA?.cancel();
      await subB?.cancel();
    },
  );
  return controller.stream;
}

/// Same for three streams.
Stream<R> combine3<A, B, C, R>(Stream<A> a, Stream<B> b, Stream<C> c, R Function(A, B, C) combiner) =>
    combine2<(A, B), C, R>(combine2<A, B, (A, B)>(a, b, (x, y) => (x, y)), c, (ab, z) => combiner(ab.$1, ab.$2, z));
