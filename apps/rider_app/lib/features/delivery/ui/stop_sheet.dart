import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/labels.dart';
import '../../../core/stop_items.dart';
import '../../../core/widgets.dart';
import '../../route/data/stop_view.dart';
import '../../shift/cubit/shift_cubit.dart';
import '../data/delivery_recorder.dart';
import '../data/photo_service.dart';

/// Opens the stop sheet. [lockoutMessage] is non-null once the delivery
/// window is closed by server time: Delivered is then disabled.
Future<void> showStopSheet(BuildContext context, StopView view, {String? lockoutMessage}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => BlocProvider.value(
    value: context.read<ShiftCubit>(),
    child: _StopSheet(view: view, lockoutMessage: lockoutMessage),
  ),
);

class _StopSheet extends StatefulWidget {
  const _StopSheet({required this.view, this.lockoutMessage});

  final StopView view;
  final String? lockoutMessage;

  @override
  State<_StopSheet> createState() => _StopSheetState();
}

class _StopSheetState extends State<_StopSheet> {
  String? _photoPath;
  String? _reason;
  bool _saving = false;
  late int _bottlesReturned = widget.view.stop.returnableQty;

  Future<void> _takePhoto() async {
    try {
      final path = await getIt<PhotoService>().takePhoto();
      if (path != null) setState(() => _photoPath = path);
    } catch (e) {
      showSnack('Camera not available.');
    }
  }

  Future<void> _record(String action) async {
    final shift = context.read<ShiftCubit>().state.shift;
    if (shift == null || _saving) return;
    setState(() => _saving = true);
    await getIt<DeliveryRecorder>().record(
      stop: widget.view.stop,
      shift: shift,
      action: action,
      reason: action == OrderStatus.notDelivered ? _reason : null,
      photoPath: _photoPath,
      bottlesReturned: action == OrderStatus.delivered ? _bottlesReturned : 0,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    showSnack(action == OrderStatus.delivered ? 'Marked delivered — saved on phone.' : 'Marked not delivered — saved on phone.');
  }

  /// Icon per reason, so the three rows are told apart at a glance.
  static IconData _reasonIcon(String reason) => switch (reason) {
    NotDeliveredReason.gateLocked => Icons.lock_outline,
    NotDeliveredReason.customerUnavailable => Icons.person_off_outlined,
    _ => Icons.wrong_location_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final view = widget.view;
    final stop = view.stop;
    // Delivered is final (the server ignores later taps). Anything else can still be changed.
    final canAct = view.status != OrderStatus.delivered;
    final locked = widget.lockoutMessage != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: stop number, name, address, status.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
                  child: Text('${stop.stopSeq}', style: theme.textTheme.titleLarge?.copyWith(color: Colors.white)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stop.customerName, style: theme.textTheme.titleLarge),
                      Text(stop.addressText, style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.riderMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(status: view.status, waiting: view.waitingToSync),
              ],
            ),
            const SizedBox(height: 12),
            // What to hand over.
            for (final item in stop.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    ProductThumb(item.name, size: 40),
                    const SizedBox(width: 12),
                    Expanded(child: Text(item.label, style: theme.textTheme.titleMedium)),
                  ],
                ),
              ),
            if (stop.instructions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('📝 ${stop.instructions}', style: theme.textTheme.bodyMedium),
              ),
            if (view.reason != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Reason: ${NotDeliveredReason.label(view.reason!)}', style: theme.textTheme.bodyMedium),
              ),
            const SizedBox(height: 16),
            if (!canAct)
              Text('Delivered. Nothing more to do here.', textAlign: TextAlign.center, style: theme.textTheme.titleMedium)
            else ...[
              if (locked)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(widget.lockoutMessage!, style: TextStyle(color: Colors.orange.shade300), textAlign: TextAlign.center),
                ),
              // The common case first and biggest: one tap.
              FilledButton.icon(
                onPressed: locked || _saving ? null : () => _record(OrderStatus.delivered),
                icon: const Icon(Icons.check_circle, size: 28),
                label: const Text('Delivered'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppTheme.riderButtonHeight),
                  backgroundColor: AppTheme.riderDelivered,
                  foregroundColor: const Color(0xFF062B14),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.gps_fixed, size: 16, color: AppTheme.riderMuted),
                  const SizedBox(width: 6),
                  Expanded(child: Text('GPS and time are saved with your tap', style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.riderMuted))),
                ],
              ),
              if (stop.returnableQty > 0) ...[
                const SizedBox(height: 10),
                _BottlesReturnedRow(
                  given: stop.returnableQty,
                  returned: _bottlesReturned,
                  onChanged: _saving ? null : (v) => setState(() => _bottlesReturned = v),
                ),
              ],
              const SizedBox(height: 10),
              _PhotoRow(path: _photoPath, onTake: _saving ? null : _takePhoto, onRemove: () => setState(() => _photoPath = null)),
              const SizedBox(height: 20),
              Text('Or, why not delivered?', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final r in NotDeliveredReason.riderChoices)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OptionCard(
                    title: NotDeliveredReason.label(r),
                    icon: _reasonIcon(r),
                    selected: _reason == r,
                    trailing: OptionTrailing.radio,
                    accent: AppTheme.riderNotDelivered,
                    onAccent: const Color(0xFF2A0B0B),
                    onTap: _saving ? null : () => setState(() => _reason = r),
                  ),
                ),
              const SizedBox(height: 4),
              FilledButton(
                onPressed: _reason == null || _saving ? null : () => _record(OrderStatus.notDelivered),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppTheme.riderButtonHeight),
                  backgroundColor: AppTheme.riderNotDelivered,
                  foregroundColor: const Color(0xFF2A0B0B),
                ),
                child: const Text('Confirm not delivered'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bottles handed over today vs. how many the customer actually gave back.
/// Starts at [given] (the common case: all of them) — the rider dials it
/// down if fewer came back.
class _BottlesReturnedRow extends StatelessWidget {
  const _BottlesReturnedRow({required this.given, required this.returned, required this.onChanged});

  final int given;
  final int returned;
  final void Function(int)? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const Icon(Icons.local_drink_outlined, size: 18, color: AppTheme.riderMuted),
        const SizedBox(width: 8),
        Expanded(child: Text('Bottles returned (of $given)', style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.riderMuted))),
        IconButton.outlined(onPressed: onChanged == null || returned <= 0 ? null : () => onChanged!(returned - 1), icon: const Icon(Icons.remove, size: 18)),
        SizedBox(width: 28, child: Text('$returned', textAlign: TextAlign.center, style: theme.textTheme.titleSmall)),
        IconButton.outlined(onPressed: onChanged == null || returned >= given ? null : () => onChanged!(returned + 1), icon: const Icon(Icons.add, size: 18)),
      ],
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.path, required this.onTake, required this.onRemove});

  final String? path;
  final VoidCallback? onTake;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (path == null) {
      return OutlinedButton.icon(
        onPressed: onTake,
        icon: const Icon(Icons.photo_camera_outlined),
        label: const Text('Add photo (optional)'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(AppTheme.riderTouchTarget)),
      );
    }
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(File(path!), width: 72, height: 72, fit: BoxFit.cover),
        ),
        const SizedBox(width: 12),
        const Expanded(child: Text('Photo added')),
        IconButton(onPressed: onTake, icon: const Icon(Icons.refresh), tooltip: 'Retake'),
        IconButton(onPressed: onRemove, icon: const Icon(Icons.delete_outline), tooltip: 'Remove'),
      ],
    );
  }
}
