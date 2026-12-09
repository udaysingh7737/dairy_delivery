import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/actions.dart';
import '../../core/money_input.dart';
import '../../core/widgets.dart';

/// Create or edit an offer. Schedule = start and end date (inclusive).
/// Amounts are typed in rupees and sent as integer paise.
class OfferDialog extends StatefulWidget {
  const OfferDialog({super.key, this.offer});

  final Offer? offer;

  @override
  State<OfferDialog> createState() => _OfferDialogState();
}

class _OfferDialogState extends State<OfferDialog> {
  late String _type = widget.offer?.type ?? 'recharge_bonus';
  late final _title = TextEditingController(text: widget.offer?.title);
  late final _min = TextEditingController(text: _rupees('minRechargePaise', '2000'));
  late final _bonus = TextEditingController(text: _rupees('bonusPaise', '100'));
  late final _days = TextEditingController(text: '${widget.offer?.params['days'] ?? 7}');
  late final _unit = TextEditingController(text: _rupees('unitPricePaise', '1'));
  late final _start = TextEditingController(text: widget.offer?.startDate ?? istDateString());
  late final _end = TextEditingController(text: widget.offer?.endDate ?? addDaysIso(istDateString(), 30));
  late final _limit = TextEditingController(text: '${widget.offer?.perCustomerLimit ?? (_type == 'recharge_bonus' ? 1 : 0)}');
  late bool _newOnly = widget.offer?.newCustomersOnly ?? false;
  bool _saving = false;
  String? _error;

  String _rupees(String key, String fallback) {
    final paise = widget.offer?.params[key];
    return paise == null ? fallback : paiseToRupeesInput(paise);
  }

  @override
  void dispose() {
    for (final c in [_title, _min, _bonus, _days, _unit, _start, _end, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  static final _date = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  Future<void> _pickDate(TextEditingController c) async {
    final current = _date.hasMatch(c.text) ? parseIsoDate(c.text) : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (picked != null) c.text = isoDate(DateTime.utc(picked.year, picked.month, picked.day));
  }

  Future<void> _save() async {
    final params = <String, int>{};
    if (_type == 'recharge_bonus') {
      final min = parseRupeesToPaise(_min.text);
      final bonus = parseRupeesToPaise(_bonus.text);
      if (min == null || min < 100 || bonus == null || bonus <= 0) {
        return setState(() => _error = 'Enter the minimum recharge and the bonus in rupees.');
      }
      // Same limits as the server (adminUpsertOffer): ₹1,00,000 minimum recharge, ₹10,000 bonus.
      if (min > 10000000 || bonus > 1000000) {
        return setState(() => _error = 'Too large: the minimum recharge can be at most ₹1,00,000 and the bonus at most ₹10,000.');
      }
      params.addAll({'minRechargePaise': min, 'bonusPaise': bonus});
    } else {
      final days = int.tryParse(_days.text.trim());
      final unit = parseRupeesToPaise(_unit.text);
      if (days == null || days < 1 || unit == null) {
        return setState(() => _error = 'Enter the number of days and the price per unit in rupees.');
      }
      if (days > 90 || unit > 1000000) {
        return setState(() => _error = 'Too large: at most 90 days, and ₹10,000 per unit.');
      }
      params.addAll({'days': days, 'unitPricePaise': unit});
    }
    final limit = int.tryParse(_limit.text.trim());
    if (_title.text.trim().isEmpty) return setState(() => _error = 'Give the offer a title customers will see.');
    if (limit == null || limit < 0) return setState(() => _error = 'Limit per customer must be 0 (unlimited) or more.');
    if (!_date.hasMatch(_start.text) || !_date.hasMatch(_end.text)) return setState(() => _error = 'Dates must look like 2026-12-31.');
    if (_end.text.compareTo(_start.text) < 0) return setState(() => _error = 'The end date must not be before the start date.');

    setState(() {
      _saving = true;
      _error = null;
    });
    final o = widget.offer;
    final ok = await runAction(
      () => getIt<FunctionsClient>().adminUpsertOffer(
        id: o?.id,
        type: _type,
        title: _title.text.trim(),
        params: params,
        startDate: _start.text,
        endDate: _end.text,
        newCustomersOnly: _type == 'intro_price' ? true : _newOnly,
        perCustomerLimit: limit,
        active: o?.active ?? true,
      ),
      success: o == null ? 'Offer created' : 'Offer saved',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  Widget _dateField(TextEditingController c, String label) => TextField(
    controller: c,
    decoration: InputDecoration(
      labelText: label,
      hintText: 'YYYY-MM-DD',
      suffixIcon: IconButton(icon: const Icon(Icons.calendar_today, size: 18), onPressed: () => _pickDate(c)),
    ),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.offer == null ? 'New offer' : 'Edit offer'),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: const [
                DropdownMenuItem(value: 'recharge_bonus', child: Text('Recharge bonus')),
                DropdownMenuItem(value: 'intro_price', child: Text('Intro price (new customers)')),
              ],
              onChanged: widget.offer == null
                  ? (v) => setState(() => _type = v ?? _type)
                  : null, // the type of a live offer must not change
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title shown to customers'),
            ),
            const SizedBox(height: 12),
            if (_type == 'recharge_bonus') ...[
              TextField(
                controller: _min,
                decoration: const InputDecoration(labelText: 'Minimum recharge (₹)', prefixText: '₹ '),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bonus,
                decoration: const InputDecoration(labelText: 'Bonus credited (₹)', prefixText: '₹ '),
              ),
            ] else ...[
              TextField(
                controller: _days,
                decoration: const InputDecoration(labelText: 'Number of delivered days'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _unit,
                decoration: const InputDecoration(labelText: 'Price per unit during the offer (₹)', prefixText: '₹ '),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _dateField(_start, 'Starts')),
                const SizedBox(width: 12),
                Expanded(child: _dateField(_end, 'Ends')),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _limit,
              decoration: const InputDecoration(labelText: 'Uses per customer (0 = unlimited)'),
            ),
            if (_type == 'recharge_bonus')
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('New customers only'),
                value: _newOnly,
                onChanged: (v) => setState(() => _newOnly = v),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      BusyButton(busy: _saving, onPressed: _save, child: const Text('Save')),
    ],
  );
}
