import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/cubit/auth_cubit.dart';
import '../features/badges/ui/badges_page.dart';
import '../features/calendar/ui/calendar_page.dart';
import '../features/catalogue/ui/catalogue_page.dart';
import '../features/home/ui/home_page.dart';
import '../features/subscriptions/ui/plan_page.dart';
import '../features/subscriptions/ui/plans_page.dart';
import '../features/subscriptions/ui/subscribe_page.dart';
import '../features/wallet/ui/wallet_page.dart';
import 'shell.dart';
import '../features/auth/ui/login_page.dart';
import '../features/auth/ui/profile_page.dart';
import '../features/auth/ui/splash_page.dart';
import '../features/auth/ui/wrong_role_page.dart';

/// Pages that belong to the sign-in journey (not reachable once signed in as a customer).
const _authPages = {'/splash', '/login', '/profile', '/wrong-role'};

/// Route guard: the ROLE CLAIM decides where the user may be.
String? _guard(AuthState auth, String location) {
  String? only(String page) => location == page ? null : page;
  return switch (auth.status) {
    AuthStatus.unknown => only('/splash'),
    AuthStatus.signedOut => only('/login'),
    AuthStatus.needsProfile => only('/profile'),
    AuthStatus.wrongRole => only('/wrong-role'),
    AuthStatus.customer => _authPages.contains(location) ? '/home' : null,
  };
}

GoRouter buildRouter(AuthCubit auth) => GoRouter(
  initialLocation: '/splash',
  refreshListenable: _StreamListenable(auth.stream),
  redirect: (context, state) => _guard(auth.state, state.matchedLocation),
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
    GoRoute(path: '/wrong-role', builder: (_, _) => const WrongRolePage()),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/plans',
              builder: (_, _) => const PlansPage(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, state) => PlanPage(subscriptionId: state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/calendar', builder: (_, _) => const CalendarPage())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/wallet', builder: (_, _) => const WalletPage())],
        ),
      ],
    ),
    GoRoute(path: '/catalogue', builder: (_, _) => const CataloguePage()),
    GoRoute(
      path: '/subscribe',
      builder: (_, state) => SubscribePage(productId: state.uri.queryParameters['product']),
    ),
    GoRoute(path: '/badges', builder: (_, _) => const BadgesPage()),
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
