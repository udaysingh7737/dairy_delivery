import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import 'app/di.dart';
import 'app/router.dart';
import 'core/widgets.dart';
import 'features/auth/cubit/auth_cubit.dart';
import 'features/shift/cubit/shift_cubit.dart';
import 'features/sync/data/sync_engine.dart';
import 'features/sync/data/sync_scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabase();
  setupDi();
  runApp(const RiderApp());
}

class RiderApp extends StatefulWidget {
  const RiderApp({super.key});

  @override
  State<RiderApp> createState() => _RiderAppState();
}

class _RiderAppState extends State<RiderApp> {
  final AuthCubit _auth = getIt<AuthCubit>();
  final ShiftCubit _shift = getIt<ShiftCubit>();
  final SyncScheduler _sync = getIt<SyncScheduler>();
  late final GoRouter _router = buildRouter(_auth);
  late final StreamSubscription<SyncReport> _reports;

  @override
  void initState() {
    super.initState();
    _reports = _sync.reports.listen(_onSynced);
    _onAuth(_auth.state);
  }

  @override
  void dispose() {
    _reports.cancel();
    _sync.stop();
    super.dispose();
  }

  /// A signed-in rider starts (or resumes) today's shift and the sync loop.
  /// Queued taps stay in SQLite across sign-out and sync on the next sign-in.
  void _onAuth(AuthState state) {
    if (state.status == AuthStatus.rider) {
      _shift.start();
      _sync.start();
    } else {
      _sync.stop();
    }
  }

  /// After a round: pull fresh order statuses, and say it out loud when the
  /// server did NOT accept a tap as-is; the rider must not assume it worked.
  void _onSynced(SyncReport report) {
    if (report.sent > 0) _shift.refresh();
    if (report.rejected > 0) {
      showSnack('${report.rejected} tap(s) rejected by the server. Open the sync queue.');
    } else if (report.needsReview > 0) {
      showSnack('${report.needsReview} delivery(ies) sent to admin for review.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _auth),
        BlocProvider.value(value: _shift),
      ],
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (_, state) => _onAuth(state),
        child: MaterialApp.router(
          title: 'Dairy Rider',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.riderDark(),
          darkTheme: AppTheme.riderDark(),
          themeMode: ThemeMode.dark,
          scaffoldMessengerKey: messengerKey,
          routerConfig: _router,
          builder: (context, child) =>
              SplashGate(title: 'Dairy Rider', tagline: 'Your morning route', background: const Color(0xFF263238), child: child),
        ),
      ),
    );
  }
}
