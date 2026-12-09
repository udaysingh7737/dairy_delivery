import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/labels.dart';
import '../../../core/maps.dart';
import '../../../core/stop_items.dart';
import '../../../core/widgets.dart';
import '../../delivery/ui/stop_sheet.dart';
import '../../shift/cubit/shift_cubit.dart';
import '../../sync/ui/sync_widgets.dart';
import '../cubit/route_cubit.dart';
import '../data/stop_view.dart';
import 'reorder_sheet.dart';
import 'route_map.dart';

/// Morning route. Only the NEXT stop is expanded (address, items, Navigate / Mark);
/// finished stops shrink and fade, the rest are one tappable line each.
/// A map/list toggle in the app bar switches to a route overview (same stops,
/// same tap-to-mark action) for a rider who wants to see the shape of the route.
class RoutePage extends StatefulWidget {
  const RoutePage({super.key});

  @override
  State<RoutePage> createState() => _RoutePageState();
}

class _RoutePageState extends State<RoutePage> {
  bool _showMap = false;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RouteCubit(shift: context.read<ShiftCubit>(), db: getIt(), clock: getIt()),
      child: BlocBuilder<RouteCubit, RouteState>(
        builder: (context, state) {
          final next = state.views.indexWhere((v) => v.status == OrderStatus.scheduled);
          return DoubleBackToExit(
            // Back from the route goes to the pickup summary (the rider's home) first.
            onBackFirst: () {
              context.go('/shift');
              return true;
            },
            child: Scaffold(
              appBar: AppBar(
                leading: IconButton(tooltip: 'Pickup summary', icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/shift')),
                title: Text('Route · ${state.done}/${state.views.length}'),
                actions: [
                  if (state.views.length > 1 && state.shift.shift != null)
                    IconButton(
                      tooltip: 'Reorder stops',
                      icon: const Icon(Icons.swap_vert),
                      onPressed: () => showReorderSheet(
                        context,
                        views: state.views,
                        date: state.shift.shift!.date,
                        shiftCubit: context.read<ShiftCubit>(),
                      ),
                    ),
                  IconButton(
                    tooltip: _showMap ? 'List view' : 'Map view',
                    icon: Icon(_showMap ? Icons.view_list_outlined : Icons.map_outlined),
                    onPressed: () => setState(() => _showMap = !_showMap),
                  ),
                  const SyncChip(),
                ],
              ),
              body: Column(
                children: [
                  if (state.views.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: LinearProgressIndicator(
                          value: state.done / state.views.length,
                          minHeight: 8,
                          backgroundColor: AppTheme.riderRaised,
                          color: AppTheme.riderDelivered,
                        ),
                      ),
                    ),
                  if (state.lockoutMessage != null) _Banner(background: const Color(0xFF3A1717), color: const Color(0xFFFECACA), icon: Icons.lock_clock, text: state.lockoutMessage!),
                  if (state.window == WindowState.unknown)
                    const _Banner(
                      background: Color(0xFF3A2410),
                      color: Color(0xFFFFC9A0),
                      icon: Icons.restart_alt,
                      text: 'Phone restarted — connect to the internet to re-check the time. Deliveries marked now may go to admin review.',
                    ),
                  if (state.shift.offline)
                    const _Banner(background: Color(0xFF2B2410), color: Color(0xFFFFD772), icon: Icons.wifi_off, text: 'Offline. Taps are saved and sync later.'),
                  Expanded(
                    child: state.views.isEmpty
                        ? const EmptyView(icon: Icons.route, message: 'No stops on your route today.')
                        : _showMap
                        ? RouteMap(views: state.views, onTapStop: (v) => showStopSheet(context, v, lockoutMessage: state.lockoutMessage))
                        : RefreshIndicator(
                            onRefresh: () => context.read<ShiftCubit>().refresh(),
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              itemCount: state.views.length,
                              itemBuilder: (context, i) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _StopCard(view: state.views[i], expanded: i == next),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({required this.view, required this.expanded});

  final StopView view;
  final bool expanded;

  void _openStop(BuildContext context) => showStopSheet(context, view, lockoutMessage: context.read<RouteCubit>().state.lockoutMessage);

  @override
  Widget build(BuildContext context) {
    final open = view.status == OrderStatus.scheduled;
    if (!open) return _DoneRow(view: view, onTap: () => _openStop(context));
    return expanded ? _NextStop(view: view, onMark: () => _openStop(context)) : _QueuedRow(view: view, onTap: () => _openStop(context));
  }
}

/// The stop to do now: full detail and the two actions.
class _NextStop extends StatelessWidget {
  const _NextStop({required this.view, required this.onMark});

  final StopView view;
  final VoidCallback onMark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stop = view.stop;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.riderCard,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.brand, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _NumberTile(number: stop.stopSeq, filled: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stop.customerName, style: theme.textTheme.titleMedium),
                    Text(stop.addressText, style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.riderMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in stop.items) Text(item.label, style: theme.textTheme.bodyMedium),
          if (stop.instructions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFF1F2A3A), borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  const Icon(Icons.sticky_note_2_outlined, size: 18, color: Color(0xFFCFE0FF)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(stop.instructions, style: theme.textTheme.bodySmall?.copyWith(color: const Color(0xFFCFE0FF)))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 12,
                child: OutlinedButton.icon(
                  onPressed: () => openNavigation(
                    lat: stop.lat,
                    lng: stop.lng,
                    address: stop.addressText,
                  ),
                  icon: const Icon(Icons.navigation_rounded, size: 20),
                  label: const Text(
                    'Navigate',
                    maxLines: 1,
                    softWrap: false,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 14,
                child: FilledButton(
                  onPressed: onMark,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  child: const Text(
                    'Mark Delivered',
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}

/// A stop still to do, but not the next one: one tappable line.
class _QueuedRow extends StatelessWidget {
  const _QueuedRow({required this.view, required this.onTap});

  final StopView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              _NumberTile(number: view.stop.stopSeq),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(view.stop.customerName, style: theme.textTheme.titleSmall),
                    Text(view.stop.addressText, style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.riderMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.riderMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Finished stop: shrunk and faded. Still tappable (a not-delivered stop can be changed).
class _DoneRow extends StatelessWidget {
  const _DoneRow({required this.view, required this.onTap});

  final StopView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final delivered = view.status == OrderStatus.delivered;
    final review = view.status == OrderStatus.needsReview;
    final (Color bg, Color fg, IconData icon) = delivered
        ? (const Color(0xFF14532D), const Color(0xFF86EFAC), Icons.check)
        : review
        ? (const Color(0xFF3B1F4B), const Color(0xFFD8B4FE), Icons.rule)
        : (const Color(0xFF4A1717), const Color(0xFFFCA5A5), Icons.close);
    final label = delivered
        ? 'Delivered'
        : view.reason != null
        ? NotDeliveredReason.label(view.reason!)
        : statusLabel(view.status);
    return Opacity(
      opacity: 0.6,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
                  child: Icon(icon, size: 20, color: fg),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(view.stop.customerName, style: theme.textTheme.titleSmall)),
                if (view.waitingToSync) ...[const Icon(Icons.cloud_upload_outlined, size: 16, color: AppTheme.butter), const SizedBox(width: 6)],
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberTile extends StatelessWidget {
  const _NumberTile({required this.number, this.filled = false});

  final int number;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: filled ? AppTheme.brand : AppTheme.riderRaised, borderRadius: BorderRadius.circular(11)),
    child: Text('$number', style: Theme.of(context).textTheme.titleSmall),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.background, required this.color, required this.icon, required this.text});

  final Color background;
  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    child: Container(
      width: double.infinity,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color))),
        ],
      ),
    ),
  );
}
