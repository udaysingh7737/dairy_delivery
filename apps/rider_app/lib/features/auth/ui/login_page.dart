import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:shared/shared.dart' show MilkDropPainter;

import '../../../app/di.dart';
import '../cubit/login_cubit.dart';
import '../data/auth_repository.dart';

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
      body: SafeArea(
        child: BlocBuilder<LoginCubit, LoginState>(
          builder: (context, state) {
            final cubit = context.read<LoginCubit>();
            final busy = state.step == LoginStep.sendingCode || state.step == LoginStep.verifying;
            final codeStep = state.step == LoginStep.enterCode || state.step == LoginStep.verifying;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 48),
                Center(
                  child: SizedBox(width: 72, height: 72, child: CustomPaint(painter: MilkDropPainter(color: theme.colorScheme.primary, highlight: Colors.white54))),
                ),
                const SizedBox(height: 16),
                Text('Dairy Rider', style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text('Morning route, 5–7 AM', style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
                const SizedBox(height: 40),
                if (!codeStep) ...[
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                    decoration: const InputDecoration(labelText: 'Mobile number', prefixText: '+91 '),
                    enabled: !busy,
                    onSubmitted: (_) => cubit.sendCode(_phone.text),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : () => cubit.sendCode(_phone.text),
                    child: busy ? const _Spinner() : const Text('Send OTP'),
                  ),
                ] else ...[
                  Text('Enter the OTP for ${state.phone}', textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text('Demo mode: the OTP is 123456', style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    decoration: const InputDecoration(labelText: '6-digit OTP'),
                    enabled: !busy,
                    onSubmitted: (_) => cubit.verifyCode(_code.text),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : () => cubit.verifyCode(_code.text),
                    child: busy ? const _Spinner() : const Text('Verify'),
                  ),
                  TextButton(onPressed: busy ? null : cubit.changeNumber, child: const Text('Change number')),
                ],
                if (state.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    state.error!,
                    style: TextStyle(color: theme.colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2));
}
