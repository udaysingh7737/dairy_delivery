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
import 'offer_dialog.dart';
import 'offers_data.dart';

class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    final today = istDateString(); // display of status only; the server decides eligibility
    return BlocProvider(
      create: (_) => StreamCubit<_OffersView>(
        () => combine2(
          repo.offers(),
          repo.redemptions(),
          // A customer who used two offers is counted once: count distinct uids.
          (o, r) => _OffersView(buildOfferRows(o, r, today), r.map((x) => x.uid).toSet().length),
        ),
      ),
      child: AdminPage(
        title: 'Offers',
        actions: [FilledButton.icon(onPressed: () => _edit(context), icon: const Icon(Icons.add), label: const Text('New offer'))],
        child: LoadableBuilder<_OffersView>(
          builder: (context, view) => view.rows.isEmpty
              ? const Center(child: Text('No offers yet.'))
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [_Summary(view: view), const SizedBox(height: 16), _Table(rows: view.rows)],
                  ),
                ),
        ),
      ),
    );
  }
}

class _OffersView {
  const _OffersView(this.rows, this.customers);

  final List<OfferRow> rows;

  /// Distinct customers who used at least one offer.
  final int customers;

  int get live => rows.where((r) => r.status == OfferStatus.live).length;
  int get discountPaise => rows.fold(0, (s, r) => s + r.discountPaise);
}

/// Three summary cards above the table. The discount card is butter-coloured: it is the money going out.
class _Summary extends StatelessWidget {
  const _Summary({required this.view});

  final _OffersView view;

  @override
  Widget build(BuildContext context) {
    Widget card(String label, String value, {Color? background, Color? border, Color? labelColor}) {
      final theme = Theme.of(context);
      return Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: background ?? Colors.white,
            border: Border.all(color: border ?? AppTheme.cardBorder),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodySmall?.copyWith(color: labelColor ?? AppTheme.mutedText)),
              Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontSize: 28, height: 36 / 28)),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        card('Live offers', '${view.live}'),
        const SizedBox(width: 12),
        card('Customers who used one', '${view.customers}'),
        const SizedBox(width: 12),
        card(
          'Total discount given',
          formatPaise(view.discountPaise),
          background: const Color(0xFFFFF8E1),
          border: const Color(0xFFFFE08A),
          labelColor: const Color(0xFF6B4800),
        ),
      ],
    );
  }
}

Future<void> _edit(BuildContext context, [Offer? offer]) => showDialog<void>(
  context: context,
  builder: (_) => OfferDialog(offer: offer),
);

Color _statusColor(OfferStatus s) => switch (s) {
  OfferStatus.live => AppTheme.accent,
  OfferStatus.scheduled => Colors.blue.shade700,
  OfferStatus.ended => Colors.grey.shade600,
  OfferStatus.off => Colors.red.shade700,
};

String _statusText(OfferStatus s) => switch (s) {
  OfferStatus.live => 'Live',
  OfferStatus.scheduled => 'Scheduled',
  OfferStatus.ended => 'Ended',
  OfferStatus.off => 'Switched off',
};

class _Table extends StatelessWidget {
  const _Table({required this.rows});

  final List<OfferRow> rows;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    // Seven columns: fill the card on a wide screen, scroll sideways on a narrow one.
    child: LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: DataTable(
            columnSpacing: 20,
            dataRowMaxHeight: 76,
            columns: const [
              DataColumn(label: Text('Offer')),
              DataColumn(label: Text('Dates')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Used'), numeric: true),
              DataColumn(label: Text('Discount given'), numeric: true),
              DataColumn(label: Text('On')),
              DataColumn(label: Text('')),
            ],
            rows: [for (final r in rows) _row(context, r)],
          ),
        ),
      ),
    ),
  );

  DataRow _row(BuildContext context, OfferRow r) {
    final o = r.offer;
    return DataRow(
      cells: [
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${offerTypeLabel(o.type)}: ${offerTerms(o)}', style: Theme.of(context).textTheme.bodySmall, softWrap: true),
              ],
            ),
          ),
        ),
        DataCell(Text('${formatIsoDate(o.startDate, pattern: 'd MMM y')}\n${formatIsoDate(o.endDate, pattern: 'd MMM y')}')),
        DataCell(StatusPill(_statusText(r.status), color: _statusColor(r.status))),
        DataCell(Text('${r.uses}× · ${r.customers} customer${r.customers == 1 ? '' : 's'}')),
        DataCell(Text(formatPaise(r.discountPaise))),
        DataCell(
          BusySwitch(
            value: o.active,
            onChanged: (v) => runAction(
              () => getIt<FunctionsClient>().adminUpsertOffer(
                id: o.id,
                type: o.type,
                title: o.title,
                params: o.params,
                startDate: o.startDate,
                endDate: o.endDate,
                newCustomersOnly: o.newCustomersOnly,
                perCustomerLimit: o.perCustomerLimit,
                active: v,
              ),
              success: v ? 'Offer switched on' : 'Offer switched off: customers no longer get it',
            ),
          ),
        ),
        DataCell(TextButton(onPressed: () => _edit(context, o), child: const Text('Edit'))),
      ],
    );
  }
}
