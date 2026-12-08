import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/data/admin_repository.dart';
import 'rider_leaderboard.dart';

/// On-time delivery leaderboard over the trailing 30 days. A one-time report
/// (not live): riderOrdersSince is a plain fetch, so this is cheap to open
/// and doesn't keep a big subscription running in the background.
Future<void> showLeaderboardDialog(BuildContext context, List<AppUser> riders) =>
    showDialog<void>(context: context, builder: (_) => _LeaderboardDialog(riders: riders));

class _LeaderboardDialog extends StatefulWidget {
  const _LeaderboardDialog({required this.riders});

  final List<AppUser> riders;

  @override
  State<_LeaderboardDialog> createState() => _LeaderboardDialogState();
}

class _LeaderboardDialogState extends State<_LeaderboardDialog> {
  static const _windowDays = 30;
  List<RiderStats>? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final today = istDateString();
      final from = addDaysIso(today, -_windowDays);
      final orders = await getIt<AdminRepository>().riderOrdersSince(from);
      if (!mounted) return;
      setState(() => _stats = buildLeaderboard(widget.riders, orders, today));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Rider leaderboard — last 30 days'),
      content: SizedBox(
        width: 560,
        child: _error != null
            ? Text(_error!, style: TextStyle(color: theme.colorScheme.error))
            : _stats == null
            ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
            : _stats!.isEmpty
            ? const Text('No riders yet.')
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Rider')),
                    DataColumn(label: Text('On time %'), numeric: true),
                    DataColumn(label: Text('Streak'), numeric: true),
                    DataColumn(label: Text('Best'), numeric: true),
                    DataColumn(label: Text('Missed'), numeric: true),
                  ],
                  rows: [
                    for (final s in _stats!)
                      DataRow(
                        cells: [
                          DataCell(Text(s.rider.name)),
                          DataCell(Text('${(s.onTimeRate * 100).round()}%')),
                          DataCell(Text('${s.currentStreak}d')),
                          DataCell(Text('${s.bestStreak}d')),
                          DataCell(Text('${s.missed}')),
                        ],
                      ),
                  ],
                ),
              ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    );
  }
}
