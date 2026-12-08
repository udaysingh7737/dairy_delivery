import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/labels.dart';
import '../../../core/widgets.dart';
import '../../shift/cubit/shift_cubit.dart';
import '../data/stop_view.dart';

/// Drag-reorder today's own stops. Saves the whole new order in one call
/// (riderReorderStops), then refreshes the cached route from the server.
Future<void> showReorderSheet(BuildContext context, {required List<StopView> views, required String date, required ShiftCubit shiftCubit}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReorderSheet(views: views, date: date, shiftCubit: shiftCubit),
    );

class _ReorderSheet extends StatefulWidget {
  const _ReorderSheet({required this.views, required this.date, required this.shiftCubit});

  final List<StopView> views;
  final String date;
  final ShiftCubit shiftCubit;

  @override
  State<_ReorderSheet> createState() => _ReorderSheetState();
}

class _ReorderSheetState extends State<_ReorderSheet> {
  final List<StopView> _order = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _order.addAll(widget.views);
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _order.removeAt(oldIndex);
      _order.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, item);
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await getIt<FunctionsClient>().riderReorderStops(date: widget.date, orderIds: [for (final v in _order) v.stop.orderId]);
      await widget.shiftCubit.refresh();
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack('Stop order saved.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Row(
                children: [
                  Expanded(child: Text('Reorder your stops', style: theme.textTheme.titleLarge)),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Save order'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                buildDefaultDragHandles: !_saving,
                itemCount: _order.length,
                onReorder: _saving ? (_, _) {} : _reorder,
                itemBuilder: (context, i) {
                  final v = _order[i];
                  return Card(
                    key: ValueKey(v.stop.orderId),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
                      title: Text(v.stop.customerName),
                      subtitle: Text(v.stop.addressText, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: StatusChip(status: v.status, waiting: v.waitingToSync),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
