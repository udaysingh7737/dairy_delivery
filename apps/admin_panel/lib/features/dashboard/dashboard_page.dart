import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/combine.dart';
import '../../core/data/admin_repository.dart';
import '../../core/page.dart';
import '../../core/stream_cubit.dart';
import '../demand/demand_card.dart';
import 'dashboard_data.dart';

/// Today's deliveries per route, live. Every number comes from a Supabase
/// snapshot, so it moves the moment a rider's offline taps sync.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final today = istDateString(); // display filter only: no business rule depends on it
    final repo = getIt<AdminRepository>();
    return BlocProvider(
      create: (_) => StreamCubit<DashboardData>(() => combine2(repo.ordersOn(today), repo.routes(), buildDashboard)),
      child: AdminPage(
        title: 'Dashboard',
        subtitle: 'Today · ${formatIsoDate(today)}',
        actions: const [StatusPill('Live', color: Color(0xFF2E7D32), icon: Icons.fiber_manual_record)],
        child: LoadableBuilder<DashboardData>(builder: (context, data) => _Body(data: data)),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 900;
        final routes = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('By route', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (data.routes.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Text('No routes yet.'))
            else
              _RouteTable(routes: data.routes),
            const SizedBox(height: 8),
            Text(
              'Skipped / paused today: ${data.skipped} · Collected today: ${formatPaise(data.collectedPaise)}',
              style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedText),
            ),
          ],
        );
        // Tomorrow's demand beside the routes: its own live stream, same one as the Demand page.
        final demand = BlocProvider(
          create: (_) => StreamCubit<DemandView>(() => demandViewStream(getIt<AdminRepository>())),
          child: LoadableBuilder<DemandView>(builder: (context, view) => DemandCard(view: view)),
        );
        return ListView(
          children: [
            _KpiRow(data: data, narrow: narrow),
            const SizedBox(height: 24),
            if (narrow) ...[routes, const SizedBox(height: 24), demand] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(flex: 5, child: routes), const SizedBox(width: 16), Expanded(flex: 4, child: demand)],
              ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }
}

/// One lead number (blue card) and four status counts.
///
/// "Delivered before 7:00 AM": a delivery only counts as delivered if it was accepted before
/// the 07:00 lockout (late taps go to Needs review), so delivered / total stops is that share.
class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.data, required this.narrow});

  final DashboardData data;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final lead = _Kpi(
      label: 'Delivered before 7:00 AM',
      value: '${data.completionPercent}%',
      note: '${data.delivered} of ${data.total} stops',
      background: AppTheme.brand,
    );
    final others = [
      _Kpi(label: 'Delivered', value: '${data.delivered}', color: AppTheme.statusColor('delivered')),
      _Kpi(label: 'Pending', value: '${data.pending}', color: AppTheme.statusColor('scheduled')),
      _Kpi(label: 'Not delivered', value: '${data.notDelivered}', color: AppTheme.statusColor('not_delivered')),
      _Kpi(label: 'Needs review', value: '${data.needsReview}', color: AppTheme.statusColor('needs_review')),
    ];
    if (narrow) {
      return Wrap(spacing: 12, runSpacing: 12, children: [SizedBox(width: 280, child: lead), for (final k in others) SizedBox(width: 160, child: k)]);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 16, child: lead),
          for (final k in others) ...[const SizedBox(width: 12), Expanded(flex: 10, child: k)],
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, this.note, this.color, this.background});

  final String label;
  final String value;
  final String? note;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onBrand = background != null;
    final muted = onBrand ? const Color(0xFFCFE0FF) : AppTheme.mutedText;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: background ?? Colors.white,
        border: Border.all(color: background ?? AppTheme.cardBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(fontSize: 28, height: 36 / 28, color: onBrand ? Colors.white : color),
          ),
          if (note != null) Text(note!, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
        ],
      ),
    );
  }
}

class _RouteTable extends StatelessWidget {
  const _RouteTable({required this.routes});

  final List<RouteTally> routes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columnSpacing: 16,
          columns: const [
            DataColumn(label: Text('Route')),
            DataColumn(label: Text('Progress')),
            DataColumn(label: Text('Done'), numeric: true),
            DataColumn(label: Text('Pending'), numeric: true),
            DataColumn(label: Text('Failed'), numeric: true),
          ],
          rows: [
            for (final r in routes)
              DataRow(
                cells: [
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.name, style: theme.textTheme.titleSmall),
                        Text('${r.total} stops', style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedText)),
                      ],
                    ),
                  ),
                  DataCell(SizedBox(width: 180, child: _StatusBar(tally: r))),
                  DataCell(Text('${r.delivered}')),
                  DataCell(Text('${r.pending}')),
                  DataCell(Text('${r.notDelivered + r.needsReview}')),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Stacked status bar: delivered, not delivered, needs review, pending (what is left).
class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.tally});

  final RouteTally tally;

  @override
  Widget build(BuildContext context) {
    final t = tally;
    final parts = [
      (t.delivered, AppTheme.statusColor('delivered')),
      (t.notDelivered, AppTheme.statusColor('not_delivered')),
      (t.needsReview, AppTheme.statusColor('needs_review')),
      (t.pending, const Color(0xFF90B8EC)),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        height: 10,
        child: t.total == 0
            ? const ColoredBox(color: Color(0xFFEEF1F6))
            : Row(
                children: [
                  for (final (count, color) in parts)
                    if (count > 0) Expanded(flex: count, child: ColoredBox(color: color)),
                ],
              ),
      ),
    );
  }
}
