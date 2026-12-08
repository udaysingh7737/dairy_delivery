import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/combine.dart';
import '../../core/data/admin_repository.dart';
import '../../core/page.dart';
import '../../core/stream_cubit.dart';
import 'customer_rows.dart';

class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    return BlocProvider(
      create: (_) => StreamCubit<List<CustomerRow>>(
        () => combine2(
          combine3(repo.customers(), repo.walletBalances(), repo.activeSubscriptions(), (c, w, s) => (c, w, s)),
          repo.products(),
          (a, products) => buildCustomerRows(a.$1, a.$2, a.$3, products),
        ),
      ),
      child: AdminPage(
        title: 'Customers',
        actions: [
          SizedBox(
            width: 300,
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(labelText: 'Search name, phone or address', prefixIcon: Icon(Icons.search), isDense: true),
            ),
          ),
        ],
        child: LoadableBuilder<List<CustomerRow>>(
          builder: (context, rows) {
            final shown = rows.where((r) => r.matches(_query)).toList();
            if (shown.isEmpty) return const Center(child: Text('No customers match.'));
            return _Table(rows: shown);
          },
        ),
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.rows});

  final List<CustomerRow> rows;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Card(
      margin: EdgeInsets.zero,
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          showCheckboxColumn: false,
          columns: const [
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Phone')),
            DataColumn(label: Text('Subscription')),
            DataColumn(label: Text('Route')),
            DataColumn(label: Text('Wallet'), numeric: true),
          ],
          rows: [
            for (final r in rows)
              DataRow(
                onSelectChanged: (_) => context.go('/customers/${r.user.uid}'),
                cells: [
                  DataCell(Text(r.user.name)),
                  DataCell(Text(r.user.phone)),
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Text(r.subscriptionSummary, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  DataCell(Text(r.user.routeId == null ? '—' : '${r.user.routeId} #${r.user.stopSeq ?? '-'}')),
                  DataCell(
                    Text(
                      formatPaise(r.balancePaise),
                      style: TextStyle(color: r.balancePaise < 0 ? Theme.of(context).colorScheme.error : null),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}
