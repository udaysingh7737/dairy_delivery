import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/ui/login_page.dart';
import '../features/auth/ui/splash_page.dart';
import '../features/complaints/complaints_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/products/products_page.dart';
import '../features/customers/customer_detail_page.dart';
import '../features/customers/customers_page.dart';
import '../features/demand/demand_page.dart';
import '../features/riders/riders_page.dart';
import '../features/offers/offers_page.dart';
import '../features/reviews/reviews_page.dart';
import '../features/settings/settings_page.dart';
import 'shell.dart';

/// Route guard driven by the role claim: only admins get past the login.
String? _guard(AuthState auth, String location) {
  String? only(String page) => location == page ? null : page;
  return switch (auth.status) {
    AuthStatus.unknown => only('/splash'),
    AuthStatus.signedOut => only('/login'),
    AuthStatus.notAdmin => only('/not-admin'),
    AuthStatus.admin => const {'/splash', '/login', '/not-admin', '/'}.contains(location) ? '/dashboard' : null,
  };
}

GoRouter buildRouter(AuthCubit auth) => GoRouter(
  initialLocation: '/splash',
  refreshListenable: _StreamListenable(auth.stream),
  redirect: (context, state) => _guard(auth.state, state.matchedLocation),
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/not-admin', builder: (_, _) => const NotAdminPage()),
    ShellRoute(
      builder: (context, state, child) => AdminShell(location: state.matchedLocation, child: child),
      routes: [
        GoRoute(path: '/dashboard', builder: (_, _) => const DashboardPage()),
        GoRoute(path: '/products', builder: (_, _) => const ProductsPage()),
        GoRoute(
          path: '/customers',
          builder: (_, _) => const CustomersPage(),
          routes: [
            GoRoute(
              path: ':uid',
              builder: (_, state) => CustomerDetailPage(uid: state.pathParameters['uid']!),
            ),
          ],
        ),
        GoRoute(path: '/demand', builder: (_, _) => const DemandPage()),
        GoRoute(path: '/riders', builder: (_, _) => const RidersPage()),
        GoRoute(path: '/offers', builder: (_, _) => const OffersPage()),
        GoRoute(path: '/reviews', builder: (_, _) => const ReviewsPage()),
        GoRoute(path: '/complaints', builder: (_, _) => const ComplaintsPage()),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      ],
    ),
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
