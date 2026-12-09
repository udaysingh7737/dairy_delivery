import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/actions.dart';
import '../../core/widgets.dart';

/// Edits an existing rider's name and/or mobile number (adminUpdateRider.ts).
/// Changing the number repoints their login to the same account — it does
/// not create a second one, unlike adding a brand-new rider by phone.
class EditRiderDialog extends StatefulWidget {
  const EditRiderDialog({super.key, required this.rider});

  final AppUser rider;

  @override
  State<EditRiderDialog> createState() => _EditRiderDialogState();
}

class _EditRiderDialogState extends State<EditRiderDialog> {
  late final _name = TextEditingController(text: widget.rider.name);
  late final _phone = TextEditingController(text: widget.rider.phone.replaceFirst('+91', ''));
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final digits = _phone.text.replaceAll(RegExp(r'\s'), '');
    if (_name.text.trim().isEmpty) return setState(() => _error = 'Enter the rider\'s name.');
    if (!RegExp(r'^\d{10}$').hasMatch(digits)) return setState(() => _error = 'Enter the 10-digit mobile number (without +91).');

    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await runAction(
      () => getIt<FunctionsClient>().adminUpdateRider(uid: widget.rider.uid, name: _name.text.trim(), phone: '+91$digits'),
      success: 'Rider details saved',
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
    return AlertDialog(
      title: const Text('Edit rider'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Mobile number', prefixText: '+91 '),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Changing the number changes how this rider signs in; it does not touch their route or history.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
        BusyButton(busy: _saving, onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
