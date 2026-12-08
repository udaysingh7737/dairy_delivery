import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:shared/shared.dart' show AppTheme, InfoPill, ProductArt, ProductKind;

import '../../../app/di.dart';
import '../cubit/login_cubit.dart';
import '../data/auth_repository.dart';
import 'otp_boxes.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => LoginCubit(getIt<AuthRepository>()), child: const _LoginView());
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _phone = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light, // white status-bar icons on the blue hero
        child: BlocBuilder<LoginCubit, LoginState>(
          builder: (context, state) {
            final cubit = context.read<LoginCubit>();
            final busy = state.step == LoginStep.sendingCode || state.step == LoginStep.verifying;
            final codeStep = state.step == LoginStep.enterCode || state.step == LoginStep.verifying;
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Hero(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Fresh milk at your door', style: theme.textTheme.headlineSmall),
                        Text('Delivered every morning, 5–7 AM', style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.mutedText)),
                        const SizedBox(height: 20),
                        if (!codeStep) ...[
                          Text('Mobile number', style: theme.textTheme.bodySmall),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                            style: theme.textTheme.bodyLarge,
                            decoration: InputDecoration(
                              prefixText: '+91  ',
                              prefixStyle: theme.textTheme.bodyLarge?.copyWith(color: AppTheme.mutedText),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                                borderSide: const BorderSide(color: AppTheme.brand, width: 1.5),
                              ),
                            ),
                            enabled: !busy,
                            onSubmitted: (_) => cubit.sendCode(_phone.text),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: busy ? null : () => cubit.sendCode(_phone.text),
                            child: busy ? const _Spinner() : const Text('Send OTP'),
                          ),
                        ] else ...[
                          Text('Enter the OTP sent to ${state.phone}', style: theme.textTheme.titleSmall),
                          const SizedBox(height: 12),
                          OtpBoxes(controller: _code, enabled: !busy, onSubmitted: () => cubit.verifyCode(_code.text)),
                          const SizedBox(height: 12),
                          const InfoPill('Demo mode: the OTP is 123456'),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: busy ? null : () => cubit.verifyCode(_code.text),
                            child: busy ? const _Spinner() : const Text('Verify'),
                          ),
                          TextButton(
                            onPressed: busy ? null : cubit.changeNumber,
                            child: Text('Change number', style: theme.textTheme.titleSmall?.copyWith(color: AppTheme.brand)),
                          ),
                        ],
                        if (state.error != null) ...[
                          const SizedBox(height: 12),
                          Text(state.error!, style: TextStyle(color: theme.colorScheme.error), textAlign: TextAlign.center),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Blue rounded header: a milk bottle and a curd cup on a lighter circle.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => Container(
    height: 300,
    padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppTheme.brand, AppTheme.brandDeep]),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
    ),
    child: Center(
      child: SizedBox(
        width: 190,
        height: 190,
        child: Stack(
          children: [
            Positioned(left: 25, top: 37, child: Container(width: 140, height: 140, decoration: const BoxDecoration(color: Color(0xFF1A73D9), shape: BoxShape.circle))),
            Positioned(left: 42, top: 166, child: Container(width: 106, height: 12, decoration: BoxDecoration(color: const Color(0xFF0A3A80), borderRadius: BorderRadius.circular(8)))),
            const Positioned(left: 56, top: 40, child: ProductArt(ProductKind.bottle, height: 77)),
            const Positioned(left: 100, top: 96, child: ProductArt(ProductKind.curd, height: 53)),
            Positioned(left: 40, top: 54, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.butter, shape: BoxShape.circle))),
          ],
        ),
      ),
    ),
  );
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2));
}
