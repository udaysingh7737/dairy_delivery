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
import 'settings_data.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    return BlocProvider(
      create: (_) => StreamCubit<(OpsSettings, List<AuditLog>)>(() => combine2(repo.settings(), repo.recentAuditLogs(), (s, l) => (s, l))),
      child: AdminPage(
        title: 'Settings',
        subtitle: 'Order cutoff and delivery window. Changes apply to the next decision the system makes.',
        child: LoadableBuilder<(OpsSettings, List<AuditLog>)>(
          builder: (context, data) => SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The key makes the form restart if the saved values change elsewhere.
                _SettingsForm(key: ValueKey(data.$1.toMap().toString()), settings: data.$1),
                const SizedBox(height: 24),
                Text('Recent admin actions', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _AuditTable(logs: data.$2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({super.key, required this.settings});

  final OpsSettings settings;

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  late final _cutoff = TextEditingController(text: widget.settings.cutoff);
  late final _lockout = TextEditingController(text: widget.settings.lockout);
  late final _start = TextEditingController(text: widget.settings.windowStart);
  late final _days = TextEditingController(text: '${widget.settings.lowBalanceDays}');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_cutoff, _lockout, _start, _days]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime(TextEditingController c) async {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(c.text);
    final initial = m == null ? const TimeOfDay(hour: 6, minute: 0) : TimeOfDay(hour: int.parse(m[1]!) % 24, minute: int.parse(m[2]!) % 60);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() => c.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
  }

  Future<void> _save() async {
    final problem = validateSettings(
      cutoff: _cutoff.text.trim(),
      lockout: _lockout.text.trim(),
      windowStart: _start.text.trim(),
      lowBalanceDays: _days.text.trim(),
    );
    if (problem != null) return setState(() => _error = problem);
    setState(() {
      _saving = true;
      _error = null;
    });
    await runAction(
      () => getIt<FunctionsClient>().adminUpdateSettings(
        cutoff: _cutoff.text.trim(),
        lockout: _lockout.text.trim(),
        windowStart: _start.text.trim(),
        lowBalanceDays: int.parse(_days.text.trim()),
      ),
      success: 'Settings saved',
    );
    if (mounted) setState(() => _saving = false);
  }

  Widget _timeField(TextEditingController c, String label, String help) => SizedBox(
    width: 260,
    child: TextField(
      controller: c,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        helperText: '$help (${hhmmLabel(c.text.trim())})',
        helperMaxLines: 3,
        suffixIcon: IconButton(icon: const Icon(Icons.schedule, size: 18), onPressed: () => _pickTime(c)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _timeField(_cutoff, 'Order cutoff', 'After this, tomorrow is locked'),
              _timeField(_start, 'Delivery window starts', 'Riders start here'),
              _timeField(_lockout, 'Delivery lockout', 'After this, deliveries can no longer be marked'),
              SizedBox(
                width: 260,
                child: TextField(
                  controller: _days,
                  decoration: const InputDecoration(
                    labelText: 'Low-balance warning (days)',
                    helperText: 'Warn when the wallet covers fewer days than this',
                    helperMaxLines: 3,
                  ),
                ),
              ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 16),
          BusyButton(busy: _saving, onPressed: _save, child: const Text('Save settings')),
        ],
      ),
    ),
  );
}

class _AuditTable extends StatelessWidget {
  const _AuditTable({required this.logs});

  final List<AuditLog> logs;

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const Text('Nothing yet.');
    return SizedBox(
      width: double.infinity,
      child: Card(
        margin: EdgeInsets.zero,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('When')),
            DataColumn(label: Text('Action')),
            DataColumn(label: Text('Target')),
            DataColumn(label: Text('Reason / detail')),
          ],
          rows: [
            for (final l in logs)
              DataRow(
                cells: [
                  DataCell(Text(l.createdAt == null ? '—' : formatIstDateTime(l.createdAt!))),
                  DataCell(Text(auditActionLabel(l.action))),
                  DataCell(Text(l.target)),
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Text(l.reason, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
