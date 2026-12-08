import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/effective_dialog.dart';
import '../../../core/weekdays.dart';
import '../../../core/widgets.dart';
import '../cubit/subscribe_cubit.dart';

class SubscribePage extends StatelessWidget {
  const SubscribePage({super.key, this.productId});

  final String? productId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubscribeCubit(getIt(), getIt(), productId: productId),
      child: Scaffold(
        appBar: AppBar(title: const Text('New plan')),
        body: BlocConsumer<SubscribeCubit, SubscribeState>(
          listenWhen: (a, b) => b.error != null && a.error != b.error,
          listener: (context, state) => showSnack(state.error!),
          builder: (context, state) {
            if (state.loading) return const LoadingView();
            if (state.products.isEmpty) {
              return state.error != null
                  ? ErrorView(message: state.error!, onRetry: () => context.read<SubscribeCubit>().load())
                  : const EmptyView(icon: Icons.storefront_outlined, message: 'No products available right now.');
            }
            return _Form(state: state);
          },
        ),
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.state});

  final SubscribeState state;

  static const _frequencies = [
    ('daily', Icons.calendar_today, 'Daily', 'Every morning'),
    ('alternate', Icons.sync_alt, 'Alternate days', 'Every other day, counted from the start date.'),
    ('weekdays', Icons.event_repeat, 'Pick days', 'Only on the weekdays you choose'),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SubscribeCubit>();
    final theme = Theme.of(context);
    final product = state.product;
    final intro = state.intro;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Product', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              // Horizontal row of small option cards: the drawing, the name, the price.
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: state.products.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final p = state.products[i];
                    return SizedBox(
                      width: 96,
                      child: OptionCard(
                        vertical: true,
                        leading: ProductArt.forProduct(p.name, height: 36),
                        title: p.name,
                        titleStyle: theme.textTheme.labelMedium,
                        subtitle: formatPaise(p.pricePaise),
                        selected: p.id == state.productId,
                        onTap: () => cubit.selectProduct(p.id),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Quantity per delivery', style: theme.textTheme.titleSmall),
                            if (product != null) Text('${product.unit} · ${formatPaise(product.pricePaise)} each', style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      QtyStepper(value: state.qty, onChanged: cubit.setQty),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('How often', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              for (final (type, icon, title, help) in _frequencies)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OptionCard(
                    icon: icon,
                    title: title,
                    subtitle: help,
                    trailing: OptionTrailing.radio,
                    selected: state.freqType == type,
                    onTap: () => cubit.setFreq(type),
                  ),
                ),
              if (state.freqType == 'weekdays')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final e in weekdayNames.entries)
                        _DayToggle(label: e.value, selected: state.days.contains(e.key), onTap: () => cubit.toggleDay(e.key)),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _pickDate(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.event, color: AppTheme.brand),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Starts ${formatIsoDate(state.startDate, pattern: 'EEEE, d MMM')}', style: theme.textTheme.titleSmall),
                              Text(
                                "Earliest: ${formatIsoDate(state.firstStartDate)} — tomorrow's order locks at ${formatHHmm(state.cutoff)}.",
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text('Change', style: theme.textTheme.labelMedium?.copyWith(color: AppTheme.brand)),
                      ],
                    ),
                  ),
                ),
              ),
              if (intro != null) ...[
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  color: const Color(0xFFFFF8E1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusCard), side: const BorderSide(color: Color(0xFFFFE08A))),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.local_offer, color: Color(0xFFB26A00)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(intro.offer.title, style: theme.textTheme.titleSmall),
                              Text(
                                '${formatPaise(intro.unitPricePaise)} per unit for your first ${intro.days} deliveries. '
                                'You save about ${formatPaise(intro.savingPaise)}. For first-time households only.',
                                style: theme.textTheme.bodySmall?.copyWith(color: const Color(0xFF6B4800)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Sticky price bar: the price never scrolls away from the button.
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppTheme.cardBorder))),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(product == null ? '' : formatPaise(product.pricePaise * state.qty), style: theme.textTheme.titleMedium),
                  Text('per delivery', style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: FilledButton(
                  onPressed: state.canSubmit ? () => _confirm(context) : null,
                  child: state.submitting
                      ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Review & confirm'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final cubit = context.read<SubscribeCubit>();
    // Dates are IST strings; the picker only needs the calendar day.
    DateTime local(String iso) {
      final d = parseIsoDate(iso);
      return DateTime(d.year, d.month, d.day);
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: local(state.startDate),
      firstDate: local(state.firstStartDate),
      lastDate: local(addDaysIso(state.firstStartDate, 60)),
    );
    if (picked != null) cubit.setStartDate(isoDate(picked));
  }

  Future<void> _confirm(BuildContext context) async {
    final cubit = context.read<SubscribeCubit>();
    final product = state.product!;
    final intro = state.intro;
    final ok = await showModalBottomSheet<bool>(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Confirm plan', style: theme.textTheme.titleLarge),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ProductThumb(product.name),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${state.qty} × ${product.name} (${product.unit})', style: theme.textTheme.titleSmall),
                              Text(
                                '${freqLabel(state.freqType, state.days.toList()..sort())} · starts ${formatIsoDate(state.startDate)}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text('${formatPaise(product.pricePaise * state.qty)} per delivery, paid from your wallet on delivery.', style: theme.textTheme.bodyMedium),
                if (intro != null) ...[
                  const SizedBox(height: 8),
                  Text('Intro offer: you save about ${formatPaise(intro.savingPaise)} if eligible.', style: theme.textTheme.bodySmall),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back'))),
                    const SizedBox(width: 8),
                    Expanded(flex: 2, child: FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Subscribe'))),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (ok != true || !context.mounted) return;

    final created = await cubit.submit();
    if (created == null || !context.mounted) return;
    final introLine = created.introApplied
        ? '\n\nIntro offer applied to your first ${intro?.days ?? 7} deliveries.'
        : intro != null
        ? '\n\nThe intro offer was not applied: it is limited to one per household and phone.'
        : '';
    await showEffectiveSheet(
      context,
      title: 'Subscribed',
      message:
          effectiveMessage(
            action: 'subscription',
            result: EffectiveResult(effectiveFrom: created.effectiveFrom, moved: created.moved),
            cutoff: state.cutoff,
          ) +
          introLine,
    );
    if (context.mounted) context.go('/plans');
  }
}

/// Round Mon…Sun toggle (first letter shown, full name for screen readers).
class _DayToggle extends StatelessWidget {
  const _DayToggle({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: Material(
      color: selected ? AppTheme.brand : Colors.white,
      shape: CircleBorder(side: selected ? BorderSide.none : const BorderSide(color: Color(0xFFE1E7F0), width: 1.5)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox.square(
          dimension: 40,
          child: Center(
            child: Text(label[0], style: Theme.of(context).textTheme.titleSmall?.copyWith(color: selected ? Colors.white : null)),
          ),
        ),
      ),
    ),
  );
}
