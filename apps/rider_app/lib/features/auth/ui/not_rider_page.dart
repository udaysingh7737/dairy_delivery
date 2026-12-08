import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/auth_cubit.dart';

/// Role guard: only accounts with the `rider` claim may use this app.
class NotRiderPage extends StatelessWidget {
  const NotRiderPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            const Icon(Icons.block, size: 64),
            const SizedBox(height: 16),
            const Text(
              'This app is for delivery riders only.\nAsk the dairy admin to add your number as a rider.',
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            FilledButton(
              onPressed: () => context.read<AuthCubit>().signOut(),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    ),
  );
}
