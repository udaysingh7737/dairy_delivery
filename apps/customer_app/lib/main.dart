import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import 'app/di.dart';
import 'app/router.dart';
import 'core/widgets.dart';
import 'features/auth/cubit/auth_cubit.dart';
import 'features/notifications/data/delivered_watcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabase();
  setupDi();
  runApp(const CustomerApp());
}

class CustomerApp extends StatefulWidget {
  const CustomerApp({super.key});

  @override
  State<CustomerApp> createState() => _CustomerAppState();
}

class _CustomerAppState extends State<CustomerApp> {
  final AuthCubit _auth = getIt<AuthCubit>();
  late final GoRouter _router = buildRouter(_auth);

  @override
  void initState() {
    super.initState();
    _onAuth(_auth.state); // the session may already be restored
  }

  void _onAuth(AuthState state) {
    if (state.status == AuthStatus.customer) {
      getIt<DeliveredWatcher>().start();
    } else {
      getIt<DeliveredWatcher>().stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _auth,
      child: BlocListener<AuthCubit, AuthState>(
        // The delivered watcher runs only while a customer is signed in.
        listenWhen: (a, b) => a.status != b.status,
        listener: (_, state) => _onAuth(state),
        child: MaterialApp.router(
          title: 'Dairy Fresh',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          scaffoldMessengerKey: messengerKey,
          routerConfig: _router,
          builder: (context, child) => SplashGate(title: 'Dairy Fresh', tagline: 'Fresh milk, every morning', child: child),
        ),
      ),
    );
  }
}
