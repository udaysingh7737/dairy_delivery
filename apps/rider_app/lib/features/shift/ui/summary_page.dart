import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/lockout_countdown.dart';
import '../../../core/stop_items.dart';
import '../../../core/widgets.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../delivery/data/location_service.dart';
import '../../sync/ui/sync_widgets.dart';
import '../cubit/shift_cubit.dart';

/// Shift start: what to load on the bike before leaving the hub.
class SummaryPage extends StatelessWidget {
  const SummaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DoubleBackToExit(
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Today's shift"),
          actions: [
            const SyncChip(),
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                final auth = context.read<AuthCubit>();
                final ok = await confirmSignOut(
                  context,
                  extra: 'Deliveries not yet synced stay on this phone and sync after you sign in again.',
                );
                if (ok) auth.signOut();
              },
            ),
          ],
        ),
        body: BlocBuilder<ShiftCubit, ShiftState>(
          builder: (context, state) => switch (state.status) {
            ShiftStatus.loading => const LoadingView(),
            ShiftStatus.needsNetwork => _NeedsNetwork(error: state.error),
            ShiftStatus.ready => _Summary(state: state),
          },
        ),
      ),
    );
  }
}

class _NeedsNetwork extends StatelessWidget {
  const _NeedsNetwork({this.error});

  final String? error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        const Spacer(),
        const Icon(Icons.wifi_off, size: 64),
        const SizedBox(height: 16),
        const Text(
          'Connect to the internet once to start your shift.\nThe route is then saved on the phone and works offline.',
          textAlign: TextAlign.center,
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(error!, textAlign: TextAlign.center),
          ),
        const Spacer(),
        FilledButton.icon(
          onPressed: () => context.read<ShiftCubit>().start(),
          icon: const Icon(Icons.refresh),
          label: const Text('Try again'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        ),
      ],
    ),
  );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

  final ShiftState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final toDeliver = state.stops.where((s) => s.serverStatus == OrderStatus.scheduled).toList();
    final totals = pickupTotals(toDeliver).entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final lockout = state.shift!.lockout;
    const soft = Color(0xFFBCD2F5);
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<ShiftCubit>().start(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                if (state.offline) ...[const _OfflineBanner(), const SizedBox(height: 12)],
                // Hero: how many stops, and how long until the window closes.
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1E3A6B), Color(0xFF132845)]),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(formatIsoDate(state.date!, pattern: 'EEEE, d MMMM'), style: theme.textTheme.bodySmall?.copyWith(color: soft)),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${state.stops.length}', style: theme.textTheme.headlineSmall?.copyWith(fontSize: 40, height: 1.1)),
                                Text('stops · ${toDeliver.length} to deliver', style: theme.textTheme.bodySmall?.copyWith(color: soft)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              LockoutCountdown(lockout: lockout, style: theme.textTheme.titleLarge?.copyWith(color: AppTheme.butter)),
                              Text('until ${formatHHmm(lockout)} lockout', style: theme.textTheme.bodySmall?.copyWith(color: soft)),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Pick up from the hub', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (totals.isEmpty)
                  const EmptyView(icon: Icons.inventory_2_outlined, message: 'Nothing to pick up — no scheduled deliveries today.')
                else
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        children: [
                          for (final (i, t) in totals.indexed) ...[
                            if (i > 0) const Divider(height: 1, color: AppTheme.riderBorder),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  // "Toned Milk (500 ml)": the drawing is picked from the name before the bracket.
                                  ProductThumb(t.key.split(' (').first),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(t.key, style: theme.textTheme.titleSmall)),
                                  // Big so it reads while loading crates.
                                  Text('${t.value}', style: theme.textTheme.headlineSmall?.copyWith(fontSize: 26)),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.cloud_done_outlined, size: 18, color: AppTheme.riderMuted),
                    const SizedBox(width: 8),
                    Text('Route saved on this phone · works offline', style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.riderMuted)),
                  ],
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: FilledButton.icon(
            onPressed: () async {
              // Ask for location now, not in the middle of the first delivery.
              await getIt<LocationService>().ensurePermission();
              if (context.mounted) context.go('/route');
            },
            icon: const Icon(Icons.route),
            label: const Text('Start deliveries'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTheme.riderButtonHeight), textStyle: theme.textTheme.titleMedium?.copyWith(fontSize: 18)),
          ),
        ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(color: const Color(0xFF2B2410), borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Row(
      children: [
        const Icon(Icons.wifi_off, size: 18, color: Color(0xFFFFD772)),
        const SizedBox(width: 8),
        Expanded(child: Text('Offline — showing the route saved on this phone.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFFFD772)))),
      ],
    ),
  );
}
