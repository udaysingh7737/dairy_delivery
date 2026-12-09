import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/actions.dart';
import '../../core/widgets.dart';

/// Resolves an open complaint, with an optional refund (credited to the
/// wallet the same way any other refund is — see adminResolveComplaint.ts).
class ResolveComplaintDialog extends StatefulWidget {
  const ResolveComplaintDialog({super.key, required this.complaint, required this.customerName});

  final Complaint complaint;
  final String customerName;

  @override
  State<ResolveComplaintDialog> createState() => _ResolveComplaintDialogState();
}

class _ResolveComplaintDialogState extends State<ResolveComplaintDialog> {
  final _note = TextEditingController();
  final _refund = TextEditingController(text: '0');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    _refund.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final refundRupees = double.tryParse(_refund.text.trim());
    if (refundRupees == null || refundRupees < 0) return setState(() => _error = 'Refund must be a number, 0 or more.');
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await runAction(
      () => getIt<FunctionsClient>().adminResolveComplaint(
        orderId: widget.complaint.id,
        refundPaise: (refundRupees * 100).round(),
        resolutionNote: _note.text.trim(),
      ),
      success: refundRupees > 0 ? 'Resolved — refunded ₹$refundRupees to ${widget.customerName}' : 'Resolved — no refund',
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
    final c = widget.complaint;
    return AlertDialog(
      title: const Text('Resolve complaint'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.customerName} — ${c.id.length > 10 ? c.id.substring(0, 10) : c.id}'),
            const SizedBox(height: 8),
            Text(c.description),
            const SizedBox(height: 12),
            TextField(
              controller: _refund,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Refund (₹, 0 for none)', prefixText: '₹ '),
            ),
            const SizedBox(height: 12),
            TextField(controller: _note, maxLines: 2, decoration: const InputDecoration(labelText: 'Note (optional)')),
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
        BusyButton(busy: _saving, onPressed: _save, child: const Text('Resolve')),
      ],
    );
  }
}
