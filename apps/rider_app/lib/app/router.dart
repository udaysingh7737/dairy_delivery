import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/ui/login_page.dart';
import '../features/auth/ui/not_rider_page.dart';
import '../features/auth/ui/splash_page.dart';
import '../features/route/ui/route_page.dart';
import '../features/shift/ui/summary_page.dart';
import '../features/sync/ui/sync_queue_page.dart';

const _authPages = {'/splash', '/login', '/not-rider'};

/// Route guard driven by the role claim.
String? _guard(AuthState auth, String location) {
  String? only(String page) => location == page ? null : page;
  return switch (auth.status) {
    AuthStatus.unknown => only('/splash'),
    AuthStatus.signedOut => only('/login'),
    AuthStatus.notRider => only('/not-rider'),
    AuthStatus.rider => _authPages.contains(location) ? '/shift' : null,
  };
}

GoRouter buildRouter(AuthCubit auth) => GoRouter(
  initialLocation: '/splash',
  refreshListenable: _StreamListenable(auth.stream),
  redirect: (context, state) => _guard(auth.state, state.matchedLocation),
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/not-rider', builder: (_, _) => const NotRiderPage()),
    GoRoute(path: '/shift', builder: (_, _) => const SummaryPage()),
    GoRoute(path: '/route', builder: (_, _) => const RoutePage()),
    GoRoute(path: '/sync', builder: (_, _) => const SyncQueuePage()),
  ],
);

/// Lets GoRouter re-run the guard whenever the auth cubit emits.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
