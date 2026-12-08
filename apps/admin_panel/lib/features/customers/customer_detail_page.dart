import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/combine.dart';
import '../../core/data/admin_repository.dart';
import '../../core/labels.dart';
import '../../core/page.dart';
import '../../core/stream_cubit.dart';
import 'proof_dialog.dart';
import 'wallet_adjust_dialog.dart';

class CustomerDetail {
  const CustomerDetail({
    required this.user,
    required this.balancePaise,
    required this.orders,
    required this.txns,
    required this.subs,
    required this.products,
  });

  final AppUser? user;
  final int balancePaise;
  final List<Order> orders;
  final List<WalletTxn> txns;
  final List<Subscription> subs;
  final Map<String, Product> products;
}

class CustomerDetailPage extends StatelessWidget {
  const CustomerDetailPage({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    return BlocProvider(
      key: ValueKey(uid),
      create: (_) => StreamCubit<CustomerDetail>(
        () => combine3(
          combine3(repo.user(uid), repo.wallet(uid), repo.ordersOfCustomer(uid), (u, w, o) => (u, w, o)),
          combine2(repo.walletTxns(uid), repo.subscriptionsOf(uid), (t, s) => (t, s)),
          repo.products(),
          (a, b, products) => CustomerDetail(
            user: a.$1,
            balancePaise: a.$2?.balancePaise ?? 0,
            orders: a.$3,
            txns: b.$1,
            subs: b.$2,
            products: {for (final p in products) p.id: p},
          ),
        ),
      ),
      child: LoadableBuilder<CustomerDetail>(
        builder: (context, d) {
          final user = d.user;
          if (user == null) {
            return AdminPage(
              title: 'Customer not found',
              child: TextButton(onPressed: () => context.go('/customers'), child: const Text('Back to customers')),
            );
          }
          return AdminPage(
            title: user.name,
            subtitle: user.phone,
            actions: [
              TextButton.icon(
                onPressed: () => context.go('/customers'),
                icon: const Icon(Icons.arrow_back),
                label: const Text('All customers'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => WalletAdjustDialog(user: user, balancePaise: d.balancePaise),
                ),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('Adjust wallet'),
              ),
            ],
            child: _Body(detail: d, user: user),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.detail, required this.user});

  final CustomerDetail detail;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.address?.text ?? 'No address'),
                        if (user.instructions.isNotEmpty) Text('Instructions: ${user.instructions}', style: theme.textTheme.bodySmall),
                        Text(
                          user.routeId == null ? 'Not on a route' : 'Route ${user.routeId}, stop ${user.stopSeq ?? '-'}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (user.bottlesOut > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('${user.bottlesOut} returnable bottle${user.bottlesOut == 1 ? '' : 's'} with them', style: theme.textTheme.bodySmall),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Wallet', style: theme.textTheme.bodySmall),
                      Text(
                        formatPaise(detail.balancePaise),
                        style: theme.textTheme.headlineSmall?.copyWith(color: detail.balancePaise < 0 ? theme.colorScheme.error : null),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const TabBar(
            tabs: [
              Tab(text: 'Orders'),
              Tab(text: 'Wallet transactions'),
              Tab(text: 'Subscriptions'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _OrdersTab(orders: detail.orders),
                _TxnsTab(txns: detail.txns),
                _SubsTab(subs: detail.subs, products: detail.products),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Scroll extends StatelessWidget {
  const _Scroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.only(top: 8, bottom: 24),
    child: SizedBox(
      width: double.infinity,
      child: Card(margin: EdgeInsets.zero, child: child),
    ),
  );
}

class _OrdersTab extends StatelessWidget {
  const _OrdersTab({required this.orders});

  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) return const Center(child: Text('No orders yet.'));
    return _Scroll(
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Date')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Items')),
          DataColumn(label: Text('Total'), numeric: true),
          DataColumn(label: Text('Proof')),
        ],
        rows: [
          for (final o in orders)
            DataRow(
              cells: [
                DataCell(Text(formatIsoDate(o.date, pattern: 'EEE, d MMM'))),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Pill(statusLabel(o.status), color: statusColor(o.status)),
                      if (o.reason != null)
                        Padding(padding: const EdgeInsets.only(left: 8), child: Text(NotDeliveredReason.label(o.reason!))),
                    ],
                  ),
                ),
                DataCell(Text(o.items.map((i) => '${i.qty} × ${i.name}${i.source == 'reward' ? ' (reward)' : ''}').join(', '))),
                DataCell(Text(o.status == OrderStatus.delivered ? formatPaise(o.totalPaise) : '—')),
                DataCell(
                  o.proof == null
                      ? const Text('—')
                      : TextButton.icon(
                          onPressed: () => showProofDialog(context, o),
                          icon: Icon(o.proof!.photoUrl == null ? Icons.place_outlined : Icons.photo_outlined, size: 18),
                          label: Text(o.proof!.photoUrl == null ? 'GPS' : 'Photo'),
                        ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _TxnsTab extends StatelessWidget {
  const _TxnsTab({required this.txns});

  final List<WalletTxn> txns;

  @override
  Widget build(BuildContext context) {
    if (txns.isEmpty) return const Center(child: Text('No transactions yet.'));
    final theme = Theme.of(context);
    return _Scroll(
      child: DataTable(
        columns: const [
          DataColumn(label: Text('When')),
          DataColumn(label: Text('Type')),
          DataColumn(label: Text('Note')),
          DataColumn(label: Text('Amount'), numeric: true),
          DataColumn(label: Text('Balance after'), numeric: true),
        ],
        rows: [
          for (final t in txns)
            DataRow(
              cells: [
                DataCell(Text(t.createdAt == null ? '—' : formatIstDateTime(t.createdAt!))),
                DataCell(Text(txnKindLabel(t.kind))),
                DataCell(
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Text(t.note, overflow: TextOverflow.ellipsis),
                  ),
                ),
                DataCell(
                  Text(
                    '${t.isCredit ? '+' : '−'}${formatPaise(t.amountPaise)}',
                    style: TextStyle(color: t.isCredit ? AppTheme.accent : theme.colorScheme.error, fontWeight: FontWeight.w600),
                  ),
                ),
                DataCell(Text(formatPaise(t.balanceAfter))),
              ],
            ),
        ],
      ),
    );
  }
}

class _SubsTab extends StatelessWidget {
  const _SubsTab({required this.subs, required this.products});

  final List<Subscription> subs;
  final Map<String, Product> products;

  @override
  Widget build(BuildContext context) {
    if (subs.isEmpty) return const Center(child: Text('No subscriptions.'));
    return _Scroll(
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Product')),
          DataColumn(label: Text('Qty'), numeric: true),
          DataColumn(label: Text('Frequency')),
          DataColumn(label: Text('Started')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Notes')),
        ],
        rows: [
          for (final s in subs)
            DataRow(
              cells: [
                DataCell(Text(products[s.productId]?.name ?? s.productId)),
                DataCell(Text('${s.qty}')),
                DataCell(Text(freqLabel(s.freq))),
                DataCell(Text(formatIsoDate(s.startDate, pattern: 'd MMM y'))),
                DataCell(Pill(s.isActive ? 'Active' : 'Cancelled', color: s.isActive ? AppTheme.accent : Colors.grey)),
                DataCell(
                  Text(
                    [
                      if (s.introOfferId != null) 'Intro offer',
                      if (s.pauses.isNotEmpty) '${s.pauses.length} pause(s)',
                      if (s.skips.isNotEmpty) '${s.skips.length} skip(s)',
                    ].join(' · '),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
