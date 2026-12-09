import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/actions.dart';
import '../../core/widgets.dart';

/// Admin decision on one needs_review order. A note is required and goes to
/// audit_logs. "Delivered" charges the wallet now (idempotently, on the
/// server); "not delivered" never charges.
class ResolveDialog extends StatefulWidget {
  const ResolveDialog({super.key, required this.order, required this.delivered});

  final Order order;
  final bool delivered;

  @override
  State<ResolveDialog> createState() => _ResolveDialogState();
}

class _ResolveDialogState extends State<ResolveDialog> {
  final _note = TextEditingController();
  late String _reason = switch (widget.order.review?.reason) {
    final r? when NotDeliveredReason.riderChoices.contains(r) => r,
    _ => NotDeliveredReason.missedDeliveryWindow,
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_note.text.trim().length < 3) return setState(() => _error = 'A note is required: it goes in the audit log.');
    setState(() {
      _saving = true;
      _error = null;
    });
    final o = widget.order;
    final ok = await runAction(
      () => getIt<FunctionsClient>().adminResolveReview(
        orderId: o.id,
        decision: widget.delivered ? 'delivered' : 'not_delivered',
        reason: widget.delivered ? null : _reason,
        note: _note.text.trim(),
      ),
      success: widget.delivered
          ? '${o.customerName} charged ${formatPaise(o.totalPaise)}'
          : '${o.customerName} marked not delivered, no charge',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return AlertDialog(
      title: Text(widget.delivered ? 'Mark delivered and charge' : 'Mark not delivered'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${o.customerName} — ${formatIsoDate(o.date)}'),
            const SizedBox(height: 4),
            Text(
              widget.delivered ? 'The wallet is debited ${formatPaise(o.totalPaise)} now.' : 'The customer is not charged.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (!widget.delivered) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                items: [
                  for (final r in [...NotDeliveredReason.riderChoices, NotDeliveredReason.missedDeliveryWindow])
                    DropdownMenuItem(value: r, child: Text(NotDeliveredReason.label(r))),
                ],
                onChanged: (v) => setState(() => _reason = v ?? _reason),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Note (required)'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        BusyButton(
          busy: _saving,
          onPressed: _save,
          child: Text(widget.delivered ? 'Charge ${formatPaise(o.totalPaise)}' : 'Mark not delivered'),
        ),
      ],
    );
  }
}
