import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart' show AppTheme, MilkDropPainter, confirmSignOut;

import '../core/data/admin_repository.dart';
import '../features/auth/cubit/auth_cubit.dart';
import 'di.dart';

class _Destination {
  const _Destination(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}

const _destinations = [
  _Destination('/dashboard', 'Dashboard', Icons.dashboard_outlined),
  _Destination('/products', 'Products', Icons.inventory_2_outlined),
  _Destination('/customers', 'Customers', Icons.people_outline),
  _Destination('/demand', 'Tomorrow\'s demand', Icons.local_shipping_outlined),
  _Destination('/riders', 'Riders & routes', Icons.two_wheeler_outlined),
  _Destination('/offers', 'Offers', Icons.local_offer_outlined),
  _Destination('/reviews', 'Needs review', Icons.rule_outlined),
  _Destination('/complaints', 'Complaints', Icons.report_problem_outlined),
  _Destination('/settings', 'Settings', Icons.settings_outlined),
];

/// Side navigation + the page. The navy rail highlights whichever destination
/// the current URL starts with (so /customers/abc keeps "Customers" lit).
/// Wide screens get the 232 px rail with labels; narrow ones an icon-only rail.
class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final selected = _destinations.indexWhere((d) => location.startsWith(d.path));
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: Row(
        children: [
          _Rail(selected: selected < 0 ? 0 : selected, wide: wide),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.selected, required this.wide});

  final int selected;
  final bool wide;

  static const _text = Color(0xFFDBE8FF);

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthCubit>().state.email;
    return Container(
      width: wide ? 232 : 76,
      color: AppTheme.brandDeep,
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(wide ? 12 : 0, 4, 0, 18),
            child: Row(
              mainAxisAlignment: wide ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                SizedBox(width: 24, height: 28, child: CustomPaint(painter: MilkDropPainter(color: Colors.white))),
                if (wide) ...[
                  const SizedBox(width: 8),
                  Text('Dairy Admin', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
                ],
              ],
            ),
          ),
          for (var i = 0; i < _destinations.length; i++)
            _RailItem(destination: _destinations[i], selected: i == selected, wide: wide),
          const Spacer(),
          if (wide && email != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: Text(email, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: _text), overflow: TextOverflow.ellipsis),
            ),
          _RailButton(
            icon: Icons.logout,
            label: 'Sign out',
            wide: wide,
            selected: false,
            onTap: () async {
              final auth = context.read<AuthCubit>();
              if (await confirmSignOut(context)) auth.signOut();
            },
          ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.destination, required this.selected, required this.wide});

  final _Destination destination;
  final bool selected;
  final bool wide;

  @override
  Widget build(BuildContext context) => _RailButton(
    icon: destination.icon,
    label: destination.label,
    wide: wide,
    selected: selected,
    // "Needs review" carries the live count of orders waiting for a decision.
    count: destination.path == '/reviews' ? const _ReviewCount() : null,
    onTap: () => context.go(destination.path),
  );
}

/// One 44 px row: icon, label, optional count chip. Selected = brand blue.
class _RailButton extends StatelessWidget {
  const _RailButton({required this.icon, required this.label, required this.wide, required this.selected, required this.onTap, this.count});

  final IconData icon;
  final String label;
  final bool wide;
  final bool selected;
  final VoidCallback onTap;
  final Widget? count;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : _Rail._text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Tooltip(
        message: wide ? '' : label,
        child: Material(
          color: selected ? AppTheme.brand : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            hoverColor: Colors.white.withValues(alpha: 0.08),
            onTap: onTap,
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 12 : 0),
                child: Row(
                  mainAxisAlignment: wide ? MainAxisAlignment.start : MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 22, color: color),
                    if (wide) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
                        ),
                      ),
                      ?count,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Butter chip with the number of orders waiting for a decision; hidden at 0.
class _ReviewCount extends StatelessWidget {
  const _ReviewCount();

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
    stream: getIt<AdminRepository>().needsReview().map((l) => l.length),
    builder: (context, snap) {
      final n = snap.data ?? 0;
      if (n == 0) return const SizedBox.shrink();
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(color: AppTheme.butter, borderRadius: BorderRadius.circular(99)),
        child: Text('$n', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: const Color(0xFF3D2A00), fontWeight: FontWeight.w700)),
      );
    },
  );
}
