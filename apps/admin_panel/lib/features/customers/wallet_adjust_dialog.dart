import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:uuid/uuid.dart';

import '../../app/di.dart';
import '../../core/actions.dart';
import '../../core/money_input.dart';
import '../../core/widgets.dart';

/// Manual credit / debit. A reason is mandatory: it is stored on the wallet
/// transaction and in audit_logs. The requestId is created when the dialog
/// opens, so a double click (or a retry after a timeout) sends the SAME id and
/// the server applies the adjustment only once.
class WalletAdjustDialog extends StatefulWidget {
  const WalletAdjustDialog({super.key, required this.user, required this.balancePaise});

  final AppUser user;
  final int balancePaise;

  @override
  State<WalletAdjustDialog> createState() => _WalletAdjustDialogState();
}

class _WalletAdjustDialogState extends State<WalletAdjustDialog> {
  final String _requestId = const Uuid().v4();
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  bool _credit = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final paise = parseRupeesToPaise(_amount.text);
    if (paise == null || paise == 0) return setState(() => _error = 'Enter an amount in rupees, e.g. 100 or 49.50.');
    if (paise > 10000000) return setState(() => _error = 'At most ₹1,00,000 per adjustment.');
    if (_reason.text.trim().length < 3) return setState(() => _error = 'A reason is required: it goes in the audit log.');
    setState(() {
      _saving = true;
      _error = null;
    });
    int? newBalance;
    final ok = await runAction(() async {
      newBalance = await getIt<FunctionsClient>().adminWalletAdjust(
        uid: widget.user.uid,
        amountPaise: _credit ? paise : -paise,
        reason: _reason.text.trim(),
        requestId: _requestId,
      );
    });
    if (!mounted) return;
    if (ok) {
      showSnack('${_credit ? 'Credited' : 'Debited'} ${formatPaise(paise)}. New balance ${formatPaise(newBalance ?? 0)}.');
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Adjust wallet — ${widget.user.name}'),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Current balance ${formatPaise(widget.balancePaise)}'),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Credit')),
              ButtonSegment(value: false, label: Text('Debit')),
            ],
            selected: {_credit},
            onSelectionChanged: (s) => setState(() => _credit = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            decoration: const InputDecoration(labelText: 'Amount (₹)', prefixText: '₹ '),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reason,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Reason (required)'),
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
      FilledButton(onPressed: _saving ? null : _save, child: Text(_credit ? 'Credit wallet' : 'Debit wallet')),
    ],
  );
}
