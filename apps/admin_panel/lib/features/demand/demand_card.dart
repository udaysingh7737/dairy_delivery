import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../core/combine.dart';
import '../../core/data/admin_repository.dart';
import '../../core/download.dart';
import 'demand_data.dart';

class DemandView {
  const DemandView(this.summary, this.cutoff);

  final DemandSummary summary;
  final String cutoff;
}

/// Tomorrow's demand as one stream: orders + the locked snapshot + the cutoff setting.
Stream<DemandView> demandViewStream(AdminRepository repo) {
  final tomorrow = addDaysIso(istDateString(), 1); // which day to look at: display filter only
  return combine3(
    repo.ordersOn(tomorrow),
    repo.demand(tomorrow),
    repo.settings(),
    (orders, doc, ops) => DemandView(buildDemand(tomorrow, orders, doc), ops.cutoff),
  );
}

/// Title row with the Open / Locked chip, a product table with drawings, and the CSV export.
/// Used on the Demand page and (smaller) beside the route table on the Dashboard.
class DemandCard extends StatelessWidget {
  const DemandCard({super.key, required this.view, this.showTitle = true});

  final DemandView view;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = view.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (showTitle) Expanded(child: Text('Tomorrow\'s demand', style: theme.textTheme.titleMedium)) else const Spacer(),
            if (d.locked)
              StatusPill(
                'Locked${d.lockedAt == null ? '' : ' ${formatIstTime(d.lockedAt!)}'}',
                color: const Color(0xFF8A5A00),
                icon: Icons.lock_outline,
              )
            else
              StatusPill('Open · locks ${formatHHmm(view.cutoff)}', color: AppTheme.brandDeep),
          ],
        ),
        const SizedBox(height: 8),
        if (d.lines.isEmpty)
          const Card(
            margin: EdgeInsets.zero,
            child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No scheduled deliveries for tomorrow.'))),
          )
        else
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: double.infinity,
              child: DataTable(
                columns: const [DataColumn(label: Text('Product')), DataColumn(label: Text('Units'), numeric: true)],
                rows: [
                  for (final l in d.lines)
                    DataRow(
                      cells: [
                        DataCell(
                          Row(
                            children: [ProductThumb(l.name, size: 36), const SizedBox(width: 10), Flexible(child: Text(l.name))],
                          ),
                        ),
                        DataCell(Text('${l.qty}', style: theme.textTheme.titleSmall)),
                      ],
                    ),
                  DataRow(
                    cells: [
                      DataCell(Text('Total units', style: theme.textTheme.titleSmall)),
                      DataCell(Text('${d.totalUnits}', style: theme.textTheme.titleSmall)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                '${d.stops} stops. ${d.locked ? 'Locked: this is the packing sheet. Orders the wallet could not cover were removed.' : 'Updates live until the cutoff.'}',
                style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedText),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: d.lines.isEmpty ? null : () => downloadTextFile('demand_${d.date}.csv', demandCsv(d)),
              icon: const Icon(Icons.download, size: 18),
              label: const Text('Export CSV'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), textStyle: theme.textTheme.titleSmall),
            ),
          ],
        ),
      ],
    );
  }
}
