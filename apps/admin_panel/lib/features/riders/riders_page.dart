import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/actions.dart';
import '../../core/combine.dart';
import '../../core/data/admin_repository.dart';
import '../../core/page.dart';
import '../../core/stream_cubit.dart';
import '../../core/widgets.dart';
import 'add_rider_dialog.dart';
import 'edit_rider_dialog.dart';
import 'leaderboard_dialog.dart';
import 'riders_data.dart';

class RidersPage extends StatefulWidget {
  const RidersPage({super.key});

  @override
  State<RidersPage> createState() => _RidersPageState();
}

class _RidersPageState extends State<RidersPage> {
  String? _selectedRouteId;

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    return BlocProvider(
      create: (_) => StreamCubit<RidersData>(() => combine3(repo.routes(), repo.riders(), repo.customers(), buildRidersData)),
      child: LoadableBuilder<RidersData>(
        builder: (context, data) {
          final selected = data.routes.where((r) => r.route.id == (_selectedRouteId ?? data.routes.firstOrNull?.route.id)).firstOrNull;
          return AdminPage(
            title: 'Riders & routes',
            actions: [
              OutlinedButton.icon(
                onPressed: () => showLeaderboardDialog(context, data.riders),
                icon: const Icon(Icons.leaderboard_outlined),
                label: const Text('Leaderboard'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => AddRiderDialog(data: data),
                ),
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Add rider'),
              ),
            ],
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 320,
                  child: ListView(
                    children: [
                      for (final r in data.routes)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          clipBehavior: Clip.antiAlias,
                          color: r.route.id == selected?.route.id ? Theme.of(context).colorScheme.primaryContainer : null,
                          child: ListTile(
                            title: Text(r.route.name, style: Theme.of(context).textTheme.titleSmall),
                            subtitle: Text(
                              '${r.rider?.name ?? 'No rider assigned'}${r.rider == null ? '' : ' · ${r.rider!.phone}'}\n${r.customers.length} customer${r.customers.length == 1 ? '' : 's'}',
                            ),
                            isThreeLine: true,
                            trailing: r.rider == null
                                ? null
                                : IconButton(
                                    tooltip: 'Edit ${r.rider!.name}',
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    onPressed: () => showDialog<void>(context: context, builder: (_) => EditRiderDialog(rider: r.rider!)),
                                  ),
                            onTap: () => setState(() => _selectedRouteId = r.route.id),
                          ),
                        ),
                      if (data.unassignedRiders.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                          child: Text('Riders without a route', style: Theme.of(context).textTheme.titleSmall),
                        ),
                        for (final r in data.unassignedRiders)
                          Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              dense: true,
                              title: Text(r.name),
                              subtitle: Text(r.phone),
                              trailing: IconButton(
                                tooltip: 'Edit ${r.name}',
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                onPressed: () => showDialog<void>(context: context, builder: (_) => EditRiderDialog(rider: r)),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: selected == null
                      ? const Center(child: Text('Add a rider with a new route to get started.'))
                      : _StopsPanel(key: ValueKey(selected.route.id), view: selected, data: data),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The customers of one route in stop order. Drag to reorder.
class _StopsPanel extends StatefulWidget {
  const _StopsPanel({super.key, required this.view, required this.data});

  final RouteView view;
  final RidersData data;

  @override
  State<_StopsPanel> createState() => _StopsPanelState();
}

class _StopsPanelState extends State<_StopsPanel> {
  List<AppUser>? _pending; // local order while the server calls run
  bool _saving = false;

  List<AppUser> get _shown => _pending ?? widget.view.customers;

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final ordered = moved(_shown, oldIndex, newIndex);
    final changes = stopChanges(ordered);
    if (changes.isEmpty) return;
    setState(() {
      _pending = ordered;
      _saving = true;
    });
    final client = getIt<FunctionsClient>();
    var ok = true;
    for (final c in changes) {
      // One at a time: each call also moves that customer's open orders.
      ok = await runAction(() => client.adminAssignCustomer(uid: c.uid, routeId: widget.view.route.id, stopSeq: c.stopSeq));
      if (!ok) break;
    }
    if (!mounted) return;
    setState(() {
      _pending = null; // go back to what the server now says
      _saving = false;
    });
    if (ok) showSnack('Stop order saved. Today\'s and tomorrow\'s open orders follow it.');
  }

  Future<void> _add(AppUser customer) async {
    final next = (widget.view.customers.map((c) => c.stopSeq ?? 0).fold(0, (a, b) => a > b ? a : b)) + 1;
    await runAction(
      () => getIt<FunctionsClient>().adminAssignCustomer(uid: customer.uid, routeId: widget.view.route.id, stopSeq: next),
      success: '${customer.name} added as stop $next',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final others = widget.data.allCustomers.where((c) => c.routeId != widget.view.route.id).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('${widget.view.route.name} — stops', style: theme.textTheme.titleMedium)),
            if (_saving)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            PopupMenuButton<AppUser>(
              tooltip: 'Add a customer to this route',
              enabled: others.isNotEmpty && !_saving,
              onSelected: _add,
              itemBuilder: (_) => [
                for (final c in others)
                  PopupMenuItem(value: c, child: Text('${c.name}${c.routeId == null ? '' : '  (now on ${c.routeId})'}')),
              ],
              child: const Chip(avatar: Icon(Icons.add, size: 18), label: Text('Add customer')),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('Drag to reorder. The rider sees stops in this order.', style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        Expanded(
          child: _shown.isEmpty
              ? const Center(child: Text('No customers on this route yet.'))
              : ReorderableListView.builder(
                  buildDefaultDragHandles: !_saving,
                  itemCount: _shown.length,
                  onReorder: _saving ? (_, _) {} : _reorder,
                  itemBuilder: (context, i) {
                    final c = _shown[i];
                    return Card(
                      key: ValueKey(c.uid),
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
                        title: Text(c.name),
                        subtitle: Text(c.address?.text ?? 'No address'),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
