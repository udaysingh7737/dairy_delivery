import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/db/rider_db.dart';
import '../../../core/labels.dart';
import '../../../core/widgets.dart';
import '../../shift/cubit/shift_cubit.dart';
import '../data/sync_scheduler.dart';

/// Every tap of the shift and what the server said about it. Rejections are
/// shown in red so the rider can call the hub instead of assuming it worked.
class SyncQueuePage extends StatefulWidget {
  const SyncQueuePage({super.key});

  @override
  State<SyncQueuePage> createState() => _SyncQueuePageState();
}

class _SyncQueuePageState extends State<SyncQueuePage> {
  bool _syncing = false;

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    final report = await getIt<SyncScheduler>().syncNow();
    if (!mounted) return;
    setState(() => _syncing = false);
    showSnack(report.error ?? (report.waiting == 0 ? 'All synced' : '${report.waiting} still waiting'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sync queue')),
      body: StreamBuilder<List<PendingEvent>>(
        stream: getIt<RiderDb>().watchEvents(),
        builder: (context, snap) {
          final events = snap.data;
          if (events == null) return const LoadingView();
          if (events.isEmpty) return const EmptyView(icon: Icons.cloud_done_outlined, message: 'Nothing marked yet today.');
          final stops = {for (final s in context.read<ShiftCubit>().state.stops) s.orderId: s};
          final waiting = events.where((e) => e.state == EventState.pending || e.state == EventState.locating).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              _SummaryCard(waiting: waiting),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < events.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _EventTile(event: events[i], customerName: stops[events[i].orderId]?.customerName),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: _syncing ? null : _syncNow,
            icon: _syncing
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.sync),
            label: const Text('Sync now'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTheme.riderButtonHeight)),
          ),
        ),
      ),
    );
  }
}

/// Top card: how many taps are still on this phone. Butter = waiting, green = all sent.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.waiting});

  final int waiting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = waiting == 0;
    final bg = done ? AppTheme.riderDelivered : AppTheme.butter;
    const fg = Color(0xFF1B1400);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppTheme.radiusCard)),
      child: Row(
        children: [
          Icon(done ? Icons.cloud_done_outlined : Icons.cloud_upload_outlined, size: 32, color: fg),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(done ? 'Everything synced' : '$waiting waiting to sync', style: theme.textTheme.titleLarge?.copyWith(color: fg)),
                Text(
                  done ? 'The server has every tap from this phone.' : 'Saved on this phone. Sends when you are online.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event, this.customerName});

  final PendingEvent event;
  final String? customerName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rejected = event.state == EventState.rejected;
    final review = event.outcome == 'needs_review';
    final waiting = event.state == EventState.pending || event.state == EventState.locating;
    final color = rejected
        ? AppTheme.riderNotDelivered
        : review
        ? Colors.orangeAccent
        : waiting
        ? Colors.lightBlue.shade200
        : AppTheme.riderDelivered;
    final action = event.action == 'delivered' ? 'Delivered' : 'Not delivered (${event.reason == null ? '-' : NotDeliveredReason.label(event.reason!)})';
    final detail = [
      if (event.why != null) whyLabel(event.why),
      if (waiting && event.lastError != null) event.lastError!,
      if (event.photoLocalPath != null) event.photoUrl != null ? 'Photo uploaded' : 'Photo on phone',
      if (event.gpsTimeMs == null && !waiting) 'No GPS fix',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            rejected
                ? Icons.error_outline
                : waiting
                ? Icons.schedule
                : Icons.check_circle_outline,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${customerName ?? event.orderId} — $action', style: theme.textTheme.titleSmall),
                if (detail.isNotEmpty) Text(detail, style: theme.textTheme.bodySmall?.copyWith(color: rejected ? color : AppTheme.riderMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(eventStateLabel(event.state, event.outcome), style: theme.textTheme.labelMedium?.copyWith(color: color)),
        ],
      ),
    );
  }
}
