import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/actions.dart';
import '../../core/widgets.dart';
import 'riders_data.dart';

/// Creates a rider account for a phone number (they then sign in with an OTP
/// in the rider app) and optionally makes them the rider of a route.
class AddRiderDialog extends StatefulWidget {
  const AddRiderDialog({super.key, required this.data});

  final RidersData data;

  @override
  State<AddRiderDialog> createState() => _AddRiderDialogState();
}

const _noRoute = '_none';
const _newRoute = '_new';

class _AddRiderDialogState extends State<AddRiderDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _routeName = TextEditingController();
  String _route = _noRoute;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _routeName.dispose();
    super.dispose();
  }

  RouteView? get _existing => widget.data.routes.where((r) => r.route.id == _route).firstOrNull;

  Future<void> _save() async {
    final digits = _phone.text.replaceAll(RegExp(r'\s'), '');
    if (_name.text.trim().isEmpty) return setState(() => _error = 'Enter the rider\'s name.');
    if (!RegExp(r'^\d{10}$').hasMatch(digits)) return setState(() => _error = 'Enter the 10-digit mobile number (without +91).');

    String? routeId;
    String? routeName;
    if (_route == _newRoute) {
      routeName = _routeName.text.trim();
      routeId = routeIdFromName(routeName);
      if (routeId.isEmpty) return setState(() => _error = 'Enter a name for the new route.');
      if (widget.data.routes.any((r) => r.route.id == routeId)) {
        return setState(() => _error = 'A route with that name already exists: pick it from the list.');
      }
    } else if (_route != _noRoute) {
      routeId = _route;
      routeName = _existing?.route.name;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await runAction(
      () => getIt<FunctionsClient>().adminCreateRider(name: _name.text.trim(), phone: '+91$digits', routeId: routeId, routeName: routeName),
      success: 'Rider ${_name.text.trim()} added',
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
    final replaced = _existing?.rider;
    return AlertDialog(
      title: const Text('Add rider'),
      content: SizedBox(
        width: 420,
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
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _route,
              decoration: const InputDecoration(labelText: 'Route'),
              items: [
                const DropdownMenuItem(value: _noRoute, child: Text('No route yet')),
                for (final r in widget.data.routes) DropdownMenuItem(value: r.route.id, child: Text(r.route.name)),
                const DropdownMenuItem(value: _newRoute, child: Text('New route…')),
              ],
              onChanged: (v) => setState(() => _route = v ?? _noRoute),
            ),
            if (_route == _newRoute) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _routeName,
                decoration: const InputDecoration(labelText: 'New route name', hintText: 'e.g. Route C — Dwarka'),
              ),
            ],
            if (replaced != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('This replaces ${replaced.name} as the rider of this route.', style: Theme.of(context).textTheme.bodySmall),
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
        BusyButton(busy: _saving, onPressed: _save, child: const Text('Add rider')),
      ],
    );
  }
}
