import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/auth_cubit.dart';

/// Rider/admin numbers can't use the customer app (role guard).
class WrongRolePage extends StatelessWidget {
  const WrongRolePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.badge_outlined, size: 56),
            const SizedBox(height: 12),
            const Text('This number belongs to a staff account.\nPlease use the rider or admin app.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => context.read<AuthCubit>().signOut(), child: const Text('Sign out')),
          ],
        ),
      ),
    ),
  );
}
