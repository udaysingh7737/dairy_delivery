import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/widgets.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../data/auth_repository.dart';
import '../data/location_service.dart';
import 'map_picker_page.dart';

/// First-time setup (no [existing]): name, address and delivery instructions,
/// then registerCustomer. Later edits (Home → "Edit profile") pass the
/// customer's current [AppUser] in and save straight back to their own row
/// (CLAUDE.md's one client write) instead of registering again.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, this.existing});

  final AppUser? existing;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ProfileCubit(getIt<AuthRepository>(), isEdit: existing != null),
    child: _ProfileView(existing: existing),
  );
}

class _ProfileView extends StatefulWidget {
  const _ProfileView({this.existing});

  final AppUser? existing;

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _address = TextEditingController(text: widget.existing?.address?.text);
  late final _instructions = TextEditingController();
  final _location = LocationService();

  // Where the milk goes: filled by "current location" or the map, then the customer
  // can still edit the address text (flat number, landmark).
  double? _lat;
  double? _lng;
  bool _locating = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _lat = existing.address?.lat;
      _lng = existing.address?.lng;
      // The saved string is presets joined with ". ": pull out the ones that
      // match a known chip and leave anything else as free text to edit.
      var rest = existing.instructions;
      for (final preset in ProfileCubit.instructionPresets) {
        if (rest == preset || rest.startsWith('$preset. ')) {
          _presets.add(preset);
          rest = rest == preset ? '' : rest.substring(preset.length + 2);
        }
      }
      _instructions.text = rest;
    }
  }

  /// GPS → address. Dialogs explain a switched-off GPS or a refused permission.
  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final p = await _location.currentPosition();
      final text = await _location.addressFor(p.lat, p.lng);
      if (!mounted) return;
      _apply(PickedLocation(lat: p.lat, lng: p.lng, text: text));
    } on LocationException catch (e) {
      if (mounted) await showLocationProblem(context, e.problem);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickOnMap() async {
    final picked = await Navigator.of(context).push<PickedLocation>(
      MaterialPageRoute(
        builder: (_) => MapPickerPage(initial: _lat == null ? null : LatLng(_lat!, _lng!), service: _location),
      ),
    );
    if (picked != null && mounted) _apply(picked);
  }

  void _apply(PickedLocation p) {
    setState(() {
      _lat = p.lat;
      _lng = p.lng;
      if (p.text != null) _address.text = p.text!;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _instructions.dispose();
    super.dispose();
  }

  /// Presets are tick-boxes; the text field is for anything extra.
  /// Saved as one line, e.g. "Ring bell. Call on arrival".
  final Set<String> _presets = {};

  void _togglePreset(String preset) => setState(() => _presets.contains(preset) ? _presets.remove(preset) : _presets.add(preset));

  String get _combinedInstructions => [
    for (final p in ProfileCubit.instructionPresets)
      if (_presets.contains(p)) p,
    if (_instructions.text.trim().isNotEmpty) _instructions.text.trim(),
  ].join('. ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit your details' : 'Your details'),
        actions: _isEdit
            ? null
            : [
                TextButton(
                  onPressed: () async {
                    final auth = context.read<AuthCubit>();
                    if (await confirmSignOut(context, extra: 'Your details have not been saved yet.')) auth.signOut();
                  },
                  child: const Text('Sign out'),
                ),
              ],
      ),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listenWhen: (a, b) => b.saved && !a.saved,
        listener: (context, state) {
          Navigator.of(context).pop();
          showSnack('Your details were saved.');
        },
        builder: (context, state) {
          final theme = Theme.of(context);
          // The phone is the account's identity: shown, never editable.
          final phone = widget.existing?.phone ?? context.read<AuthCubit>().state.phone ?? '';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Section(
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppTheme.brandTint,
                          child: const Icon(Icons.person, color: AppTheme.brand, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TextField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(labelText: 'Full name'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: phone,
                      readOnly: true,
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'Mobile number',
                        prefixIcon: Icon(Icons.phone_outlined),
                        suffixIcon: Icon(Icons.lock_outline, size: 18),
                        helperText: 'Your login number can\'t be changed',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _Section(
                icon: Icons.location_on,
                title: 'Delivery location',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _locating ? null : _useCurrentLocation,
                            icon: _locating
                                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.my_location),
                            label: const Text('Current location'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(onPressed: _pickOnMap, icon: const Icon(Icons.map_outlined), label: const Text('Pick on map')),
                        ),
                      ],
                    ),
                    if (_lat != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, size: 18, color: theme.colorScheme.primary),
                            const SizedBox(width: 6),
                            Text('Location saved', style: theme.textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _address,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Delivery address', hintText: 'House no, street, area, landmark'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _Section(
                icon: Icons.inventory_2_outlined,
                title: 'Delivery instructions',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final preset in ProfileCubit.instructionPresets)
                          FilterChip(label: Text(preset), selected: _presets.contains(preset), onSelected: (_) => _togglePreset(preset)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _instructions,
                      maxLength: 200,
                      decoration: const InputDecoration(labelText: 'Anything else? (optional)', hintText: 'e.g. Call when you reach the gate'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(state.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            FilledButton(
              onPressed: state.saving
                  ? null
                  : () => context.read<ProfileCubit>().submit(
                      name: _name.text,
                      address: _address.text,
                      lat: _lat,
                      lng: _lng,
                      instructions: _combinedInstructions,
                    ),
              child: state.saving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_isEdit ? 'Save changes' : 'Save and continue'),
            ),
          ],
          );
        },
      ),
    );
  }
}

/// White rounded card with an optional icon + heading, used to group the form.
class _Section extends StatelessWidget {
  const _Section({required this.child, this.icon, this.title});

  final Widget child;
  final IconData? icon;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[Icon(icon, color: AppTheme.brand, size: 22), const SizedBox(width: 8)],
                Text(title!, style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}
