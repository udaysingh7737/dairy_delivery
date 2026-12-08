import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import 'app/di.dart';
import 'app/router.dart';
import 'core/widgets.dart';
import 'features/auth/cubit/auth_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabase();
  setupDi();
  runApp(const AdminApp());
}

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  final AuthCubit _auth = getIt<AuthCubit>();
  late final GoRouter _router = buildRouter(_auth);

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _auth,
      child: MaterialApp.router(
        title: 'Dairy — Admin',
        debugShowCheckedModeBanner: false,
        theme: _adminTheme(),
        scaffoldMessengerKey: messengerKey,
        routerConfig: _router,
        builder: (context, child) => SplashGate(title: 'Dairy Admin', tagline: 'Orders, riders and demand', child: child),
      ),
    );
  }
}

/// The shared light theme plus the admin table look: pale header row with small grey
/// labels, 56 px rows, hairline dividers (design/ui_mockups.html "table.t").
ThemeData _adminTheme() {
  final base = AppTheme.light();
  final text = base.textTheme;
  return base.copyWith(
    dataTableTheme: DataTableThemeData(
      headingRowColor: const WidgetStatePropertyAll(Color(0xFFFAFBFD)),
      headingTextStyle: text.labelMedium?.copyWith(color: AppTheme.mutedText),
      dataTextStyle: text.bodyMedium,
      dataRowMinHeight: 56,
      dataRowMaxHeight: 76,
      dividerThickness: 1,
    ),
  );
}
