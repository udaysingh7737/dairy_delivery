import 'package:shared/shared.dart';

class ProductDemand {
  const ProductDemand({required this.productId, required this.name, required this.qty});

  final String productId;
  final String name;
  final int qty;
}

/// What to prepare for one day: totals per product plus how many stops.
class DemandSummary {
  const DemandSummary({required this.date, required this.lines, required this.stops, required this.locked, this.lockedAt});

  final String date;
  final List<ProductDemand> lines;
  final int stops;
  final bool locked;
  final DateTime? lockedAt;

  int get totalUnits => lines.fold(0, (s, l) => s + l.qty);
}

/// Demand = the sum of the day's `scheduled` orders (CLAUDE.md: one source of
/// truth, never a second copy). Skipped, paused and low-balance orders are
/// not scheduled, so they are not counted. Free reward items still need stock.
///
/// After the cutoff the tick job writes `demand/{date}` with locked = true and
/// that locked snapshot is what the dairy produces against, so once it exists
/// we show it instead of recomputing.
DemandSummary buildDemand(String date, List<Order> orders, Demand? lockedDoc) {
  final scheduled = orders.where((o) => o.status == OrderStatus.scheduled).toList();

  List<ProductDemand> lines;
  if (lockedDoc != null && lockedDoc.locked) {
    lines = [for (final e in lockedDoc.items.entries) ProductDemand(productId: e.key, name: e.value.name, qty: e.value.qty)];
  } else {
    final qtyById = <String, int>{};
    final nameById = <String, String>{};
    for (final o in scheduled) {
      for (final i in o.items) {
        qtyById[i.productId] = (qtyById[i.productId] ?? 0) + i.qty;
        nameById[i.productId] = '${i.name} (${i.unit})';
      }
    }
    lines = [for (final id in qtyById.keys) ProductDemand(productId: id, name: nameById[id]!, qty: qtyById[id]!)];
  }
  lines.sort((a, b) => a.name.compareTo(b.name));

  return DemandSummary(
    date: date,
    lines: lines,
    stops: scheduled.length,
    locked: lockedDoc?.locked ?? false,
    lockedAt: lockedDoc?.lockedAt,
  );
}

/// One CSV cell: quoted when it holds a comma, quote or newline.
String _cell(String v) => v.contains(RegExp('[",\n]')) ? '"${v.replaceAll('"', '""')}"' : v;

/// "date,product,quantity" rows for the dairy's production sheet.
String demandCsv(DemandSummary d) {
  final rows = <String>[
    'date,product,quantity',
    for (final l in d.lines) '${d.date},${_cell(l.name)},${l.qty}',
    '${d.date},TOTAL UNITS,${d.totalUnits}',
  ];
  return '${rows.join('\n')}\n';
}
