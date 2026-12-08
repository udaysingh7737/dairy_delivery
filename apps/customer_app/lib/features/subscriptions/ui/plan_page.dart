import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/effective_dialog.dart';
import '../../../core/ist_clock.dart';
import '../../../core/weekdays.dart';
import '../../../core/widgets.dart';
import '../../home/data/low_balance.dart';
import '../cubit/plan_cubit.dart';

class PlanPage extends StatelessWidget {
  const PlanPage({super.key, required this.subscriptionId});

  final String subscriptionId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PlanCubit(getIt(), getIt(), subscriptionId),
      child: Scaffold(
        appBar: AppBar(title: const Text('Manage plan')),
        body: BlocConsumer<PlanCubit, PlanState>(
          listenWhen: (a, b) => b.error != null && a.error != b.error,
          listener: (context, state) => showSnack(state.error!),
          builder: (context, state) {
            if (!state.loaded) return const LoadingView();
            final sub = state.subscription;
            if (sub == null) return ErrorView(message: state.error ?? 'Subscription not found.');
            return _PlanBody(state: state, sub: sub);
          },
        ),
      ),
    );
  }
}

class _PlanBody extends StatelessWidget {
  const _PlanBody({required this.state, required this.sub});

  final PlanState state;
  final Subscription sub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = const IstClock().today();
    final product = state.product;
    final name = product?.name ?? sub.productId;
    final upcomingSkips = sub.skips.where((d) => d.compareTo(today) >= 0).toList()..sort();
    final upcomingPauses = sub.pauses.where((p) => p.to.compareTo(today) >= 0).toList();
    final qtyChanges = sub.qtyChanges.where((q) => q.from.compareTo(today) > 0).toList();
    final currentQty = qtyOn(sub, today);
    final tomorrow = context.read<PlanCubit>().tomorrow;
    final busy = state.busy;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary card: what this plan is.
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ProductThumb(name, size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$currentQty × $name', style: theme.textTheme.titleMedium),
                      Text(
                        [
                          freqLabel(sub.freq.type, sub.freq.days),
                          'since ${formatIsoDate(sub.startDate, pattern: 'd MMM')}',
                          if (product != null) '${product.unit} · ${formatPaise(product.pricePaise)} each',
                        ].join(' · '),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                sub.isActive ? const StatusPill('Active', color: AppTheme.accent) : const StatusPill('Cancelled', color: Color(0xFF757575)),
              ],
            ),
          ),
        ),
        // What is already planned on this subscription (skips, pauses, quantity changes, intro offer).
        if (!sub.isActive || sub.introOfferId != null || qtyChanges.isNotEmpty || upcomingSkips.isNotEmpty || upcomingPauses.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  if (!sub.isActive) _Info('Cancelled', sub.endDate != null ? 'No deliveries from ${formatIsoDate(sub.endDate!)}' : 'Yes'),
                  if (sub.introOfferId != null) const _Info('Offer', 'Intro price on first deliveries'),
                  for (final q in qtyChanges) _Info('Qty change', '${q.qty} from ${formatIsoDate(q.from)}'),
                  if (upcomingSkips.isNotEmpty) _Info('Skipped', upcomingSkips.map(formatIsoDate).join(', ')),
                  for (final p in upcomingPauses) _Info('Paused', '${formatIsoDate(p.from)} – ${formatIsoDate(p.to)}'),
                ],
              ),
            ),
          ),
        ],
        if (sub.isActive) ...[
          const SizedBox(height: 16),
          Text('What do you want to do?', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          // Every action is one OptionCard that also says what will happen.
          _action(Icons.skip_next, const Color(0xFFEEEEEE), const Color(0xFF424242), 'Skip tomorrow', 'No delivery on ${formatIsoDate(tomorrow)}', busy, () => _skipTomorrow(context)),
          _action(Icons.event_busy, const Color(0xFFEEF4FD), AppTheme.brand, 'Skip another day', 'Pick any future date', busy, () => _skipDay(context)),
          _action(Icons.beach_access, const Color(0xFFE0F2F1), const Color(0xFF00838F), 'Pause for vacation', 'Your streak stays frozen', busy, () => _pause(context)),
          _action(Icons.exposure, const Color(0xFFFFF4CC), const Color(0xFFB26A00), 'Change quantity', 'From the next open day', busy, () => _qty(context, currentQty)),
          _action(Icons.cancel_outlined, const Color(0xFFFDECEA), const Color(0xFFC62828), 'Cancel plan', 'Stops after locked days', busy, () => _cancel(context)),
          const SizedBox(height: 4),
          InfoPill('Changes for tomorrow close at ${formatHHmm(state.cutoff)} tonight.', icon: Icons.schedule),
        ],
      ],
    );
  }

  Widget _action(IconData icon, Color bg, Color fg, String title, String subtitle, bool busy, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: OptionCard(
      icon: icon,
      iconBackground: bg,
      iconColor: fg,
      title: title,
      subtitle: subtitle,
      trailing: OptionTrailing.chevron,
      onTap: busy ? null : onTap,
    ),
  );

  /// [requested] is the day the customer picked for a skip: the sheet then shows it and the day it moved to.
  Future<void> _show(BuildContext context, String title, String action, EffectiveResult? result, {String? requested}) async {
    if (result == null) return;
    await showEffectiveSheet(
      context,
      title: title,
      message: effectiveMessage(action: action, result: result, cutoff: state.cutoff),
      days: requested == null ? const [] : skipDays(requested: requested, result: result),
    );
  }

  Future<void> _skipTomorrow(BuildContext context) async {
    final cubit = context.read<PlanCubit>();
    final sure = await confirmDialog(
      context,
      title: 'Skip tomorrow?',
      message: 'No delivery on ${formatIsoDate(cubit.tomorrow)}. You won\'t be charged for it.',
      confirmLabel: 'Yes, skip',
      cancelLabel: 'Keep delivery',
      icon: Icons.skip_next,
    );
    if (!sure || !context.mounted) return;
    final result = await cubit.skip(cubit.tomorrow);
    if (!context.mounted) return;
    await _show(context, 'Skip saved', 'skip', result, requested: cubit.tomorrow);
  }

  DateTime _local(String iso) {
    final d = parseIsoDate(iso);
    return DateTime(d.year, d.month, d.day);
  }

  Future<void> _skipDay(BuildContext context) async {
    final cubit = context.read<PlanCubit>();
    final first = _local(cubit.firstEditableDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: first,
      firstDate: first,
      lastDate: first.add(const Duration(days: 60)),
    );
    if (picked == null || !context.mounted) return;
    final result = await cubit.skip(isoDate(picked));
    if (!context.mounted) return;
    await _show(context, 'Skip saved', 'skip', result, requested: isoDate(picked));
  }

  Future<void> _pause(BuildContext context) async {
    final cubit = context.read<PlanCubit>();
    final first = _local(cubit.firstEditableDate);
    final range = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: first.add(const Duration(days: 90)),
      helpText: 'Pause deliveries',
    );
    if (range == null || !context.mounted) return;
    final result = await cubit.pause(isoDate(range.start), isoDate(range.end));
    if (!context.mounted) return;
    await _show(context, 'Pause saved', 'pause', result);
  }

  Future<void> _qty(BuildContext context, int current) async {
    final cubit = context.read<PlanCubit>();
    final qty = await showDialog<int>(
      context: context,
      builder: (_) => _QtyDialog(initial: current),
    );
    if (qty == null || qty == current || !context.mounted) return;
    final result = await cubit.changeQty(qty);
    if (!context.mounted) return;
    await _show(context, 'Quantity updated', 'new quantity', result);
  }

  Future<void> _cancel(BuildContext context) async {
    final cubit = context.read<PlanCubit>();
    final ok = await confirmDialog(
      context,
      title: 'Cancel subscription?',
      message: 'Deliveries stop from the first day that is not locked yet. You can start a new plan any time.',
      confirmLabel: 'Cancel plan',
      cancelLabel: 'Keep it',
      icon: Icons.cancel_outlined,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final result = await cubit.cancel();
    if (!context.mounted) return;
    await _show(context, 'Subscription cancelled', 'cancellation', result);
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.outline)),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _QtyDialog extends StatefulWidget {
  const _QtyDialog({required this.initial});

  final int initial;

  @override
  State<_QtyDialog> createState() => _QtyDialogState();
}

class _QtyDialogState extends State<_QtyDialog> {
  late int _qty = widget.initial;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Quantity per delivery'),
    content: Row(mainAxisAlignment: MainAxisAlignment.center, children: [QtyStepper(value: _qty, onChanged: (v) => setState(() => _qty = v))]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      FilledButton(onPressed: () => Navigator.pop(context, _qty), child: const Text('Save')),
    ],
  );
}
