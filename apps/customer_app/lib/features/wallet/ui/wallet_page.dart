import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';
import '../../../core/widgets.dart';
import '../../home/data/low_balance.dart';
import '../cubit/wallet_cubit.dart';

class WalletPage extends StatelessWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => WalletCubit(getIt(), getIt()),
      child: Scaffold(
        appBar: AppBar(title: const Text('Wallet')),
        body: BlocConsumer<WalletCubit, WalletState>(
          listenWhen: (a, b) => b.message != null && a.message != b.message,
          listener: (context, state) => showSnack(state.message!),
          builder: (context, state) {
            if (state.error != null && (state.wallet == null || state.txns == null)) return ErrorView(message: state.error!);
            if (state.isLoading) return const LoadingView();
            final txns = state.txns!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _Balance(balancePaise: state.wallet!.balancePaise),
                const SizedBox(height: 16),
                _Recharge(state: state),
                const SizedBox(height: 16),
                Text('Statement', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                if (txns.isEmpty)
                  const EmptyView(icon: Icons.receipt_long_outlined, message: 'No transactions yet.')
                else
                  for (final month in _monthlyStatements(txns)) ...[
                    _MonthHeader(month: month),
                    const SizedBox(height: 4),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: Column(
                          children: [
                            for (final (i, t) in month.txns.indexed) ...[
                              if (i > 0) const Divider(height: 1, color: Color(0xFFEEF1F6)),
                              _TxnTile(txn: t),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Gradient balance card. "Covers about N days" = balance / the plans' average daily cost
/// (same formula as the Home low-balance banner), so it needs the subscriptions and prices.
class _Balance extends StatefulWidget {
  const _Balance({required this.balancePaise});

  final int balancePaise;

  @override
  State<_Balance> createState() => _BalanceState();
}

class _BalanceState extends State<_Balance> {
  final _subs = <StreamSubscription<dynamic>>[];
  List<Subscription>? _plans;
  Map<String, Product>? _products;

  @override
  void initState() {
    super.initState();
    final repo = getIt<CustomerRepository>();
    _subs.add(repo.subscriptions().listen((v) => setState(() => _plans = v), onError: (_) {}));
    _subs.add(repo.products().listen((v) => setState(() => _products = v), onError: (_) {}));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daily = _plans == null || _products == null ? 0 : averageDailyCostPaise(_plans!, _products!, const IstClock().tomorrow());
    final days = daily > 0 && widget.balancePaise > 0 ? widget.balancePaise ~/ daily : null;
    const soft = Color(0xFFCFE0FF);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.brand, AppTheme.brandDeep]),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -8,
              bottom: -34,
              child: Opacity(
                opacity: 0.16,
                child: SizedBox(width: 120, height: 120, child: CustomPaint(painter: MilkDropPainter())),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Balance', style: theme.textTheme.bodySmall?.copyWith(color: soft)),
                Text(
                  formatPaise(widget.balancePaise),
                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 32, height: 40 / 32, color: widget.balancePaise < 0 ? const Color(0xFFFFB4AB) : Colors.white),
                ),
                Text(
                  [if (days != null) 'Covers about $days ${days == 1 ? 'day' : 'days'}', 'not delivered = never charged'].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(color: soft),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Recharge extends StatelessWidget {
  const _Recharge({required this.state});

  final WalletState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WalletCubit>();
    final theme = Theme.of(context);
    final bonus = state.bonusFor(state.selectedPaise);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Add money', style: theme.textTheme.titleSmall),
        // 8 px top room: the bonus ribbon hangs over the card's top edge.
        const SizedBox(height: 16),
        // IntrinsicHeight gives the stretch row a finite height to work with
        // (a bare Row would ask its Expanded children to stretch to infinity
        // inside the Column's unbounded ListView height).
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, amount) in rechargeAmounts.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: OptionCard(
                    vertical: true,
                    title: formatPaiseShort(amount),
                    titleStyle: theme.textTheme.titleMedium,
                    subtitle: state.bonusFor(amount) == null ? 'No bonus' : 'Wallet gets ${formatPaiseShort(amount + state.bonusFor(amount)!.bonusPaise)}',
                    ribbon: state.bonusFor(amount) == null ? null : '+${formatPaiseShort(state.bonusFor(amount)!.bonusPaise)} bonus',
                    selected: state.selectedPaise == amount,
                    onTap: () => cubit.select(amount),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (bonus != null) ...[
          const SizedBox(height: 12),
          InfoPill('${bonus.title}: +${formatPaise(bonus.bonusPaise)} bonus', icon: Icons.redeem),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed: state.busy ? null : () => _recharge(context),
          child: state.busy
              ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
              : Text('Pay ${formatPaise(state.selectedPaise)}'),
        ),
        const SizedBox(height: 4),
        Text('Choose Razorpay or Paytm on the next step', textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
      ],
    );
  }

  Future<void> _recharge(BuildContext context) async {
    final cubit = context.read<WalletCubit>();
    final gateway = await _pickGateway(context);
    if (gateway == null || !context.mounted) return;
    cubit.selectGateway(gateway);
    // DEMO: no gateway call. Preview the bonus locally; the server credits on confirm.
    final preview = cubit.state.bonusFor(cubit.state.selectedPaise);
    final order = (amountPaise: cubit.state.selectedPaise, bonusPaise: preview?.bonusPaise ?? 0, offerTitle: preview?.title);

    // The server's bonus, shown before paying.
    final go = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Confirm recharge', style: theme.textTheme.titleLarge),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _SumRow('You pay', formatPaise(order.amountPaise)),
                        if (order.bonusPaise > 0) _SumRow(order.offerTitle ?? 'Bonus', '+${formatPaise(order.bonusPaise)}', color: AppTheme.accent),
                        const Divider(height: 20, color: Color(0xFFD6E0EE)),
                        _SumRow('Wallet credit', formatPaise(order.amountPaise + order.bonusPaise), strong: true),
                      ],
                    ),
                  ),
                ),
                if (order.bonusPaise == 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text('No bonus applies to this amount.', style: theme.textTheme.bodySmall)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel'))),
                    const SizedBox(width: 8),
                    Expanded(flex: 2, child: FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Pay'))),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (go != true || !context.mounted) return;

    final result = await cubit.demoPay();
    if (result == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
        title: const Text('Recharge successful'),
        content: Text(
          [
            '${formatPaise(result.creditedPaise)} added.',
            if (result.bonusPaise > 0) '${formatPaise(result.bonusPaise)} bonus added.',
            'New balance: ${formatPaise(result.balancePaise)}',
          ].join('\n'),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }
}

/// Shown after the customer taps Pay: which gateway to pay with.
Future<RechargeGateway?> _pickGateway(BuildContext context) {
  final selected = context.read<WalletCubit>().state.gateway;
  return showModalBottomSheet<RechargeGateway>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      Widget option(RechargeGateway g, String title, String subtitle, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: OptionCard(
          title: title,
          subtitle: subtitle,
          icon: icon,
          selected: selected == g,
          trailing: OptionTrailing.radio,
          onTap: () => Navigator.pop(context, g),
        ),
      );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pay with', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Choose how you want to add money', style: theme.textTheme.bodySmall),
              const SizedBox(height: 14),
              option(RechargeGateway.razorpay, 'Razorpay', 'UPI or card', Icons.account_balance_outlined),
              option(RechargeGateway.paytm, 'Paytm', 'UPI, card or Paytm wallet', Icons.account_balance_wallet_outlined),
            ],
          ),
        ),
      );
    },
  );
}

class _SumRow extends StatelessWidget {
  const _SumRow(this.label, this.value, {this.color, this.strong = false});

  final String label;
  final String value;
  final Color? color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (strong ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium)?.copyWith(color: color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [Expanded(child: Text(label, style: style)), Text(value, style: style?.copyWith(fontWeight: FontWeight.w500))]),
    );
  }
}

/// One line per money movement. A delivery that used the intro offer also
/// shows the saving on its own line (the server appends it to the note after " · ").
class _TxnTile extends StatelessWidget {
  const _TxnTile({required this.txn});

  final WalletTxn txn;

  static final _isoDate = RegExp(r'\d{4}-\d{2}-\d{2}');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parts = txn.note.split(' · ');
    final main = parts.first.replaceAllMapped(_isoDate, (m) => formatIsoDate(m[0]!));
    final extras = parts.skip(1).toList();
    final (IconData icon, String title, Color bg, Color fg) = switch (txn.kind) {
      'delivery' => (Icons.local_shipping_outlined, 'Delivery', const Color(0xFFE8F5E9), const Color(0xFF2E7D32)),
      'recharge' => (Icons.account_balance_wallet_outlined, 'Recharge', AppTheme.brandTint, AppTheme.brand),
      'bonus' => (Icons.card_giftcard, 'Recharge bonus', const Color(0xFFFFF4CC), const Color(0xFFB26A00)),
      'reward' => (Icons.emoji_events_outlined, 'Streak reward', const Color(0xFFFFF4CC), const Color(0xFFB26A00)),
      'refund' => (Icons.undo, 'Refund', AppTheme.brandTint, AppTheme.brand),
      _ => (Icons.edit_note, 'Adjustment', const Color(0xFFEEEEEE), const Color(0xFF424242)),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                Text(main, style: theme.textTheme.bodySmall),
                // The saving line (e.g. intro price) in green.
                for (final e in extras) Text(e, style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.accent, fontWeight: FontWeight.w600)),
                if (txn.createdAt != null) Text(formatIstDateTime(txn.createdAt!), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${txn.isCredit ? '+' : '−'}${formatPaise(txn.amountPaise)}',
                style: AppTheme.price(theme.textTheme.titleSmall).copyWith(color: txn.isCredit ? AppTheme.accent : null),
              ),
              Text('Bal ${formatPaise(txn.balanceAfter)}', style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

/// One month's worth of transactions, newest first (txns already arrive sorted).
class _MonthStatement {
  const _MonthStatement({required this.label, required this.txns, required this.netPaise});

  final String label;
  final List<WalletTxn> txns;
  final int netPaise;
}

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Groups a (newest-first) transaction list into monthly statements, newest month first.
List<_MonthStatement> _monthlyStatements(List<WalletTxn> txns) {
  final byMonth = <String, List<WalletTxn>>{};
  for (final t in txns) {
    final created = t.createdAt;
    final key = created == null ? '0000-00' : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}';
    byMonth.putIfAbsent(key, () => []).add(t);
  }
  final keys = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final key in keys)
      _MonthStatement(
        label: key == '0000-00' ? 'Date unknown' : '${_monthNames[int.parse(key.substring(5)) - 1]} ${key.substring(0, 4)}',
        txns: byMonth[key]!,
        netPaise: byMonth[key]!.fold(0, (sum, t) => sum + t.signedPaise),
      ),
  ];
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.month});

  final _MonthStatement month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final net = month.netPaise;
    return Row(
      children: [
        Expanded(child: Text(month.label, style: theme.textTheme.titleSmall)),
        Text(
          '${net >= 0 ? '+' : '−'}${formatPaise(net.abs())} net',
          style: theme.textTheme.bodySmall?.copyWith(color: net >= 0 ? AppTheme.accent : AppTheme.mutedText),
        ),
      ],
    );
  }
}
