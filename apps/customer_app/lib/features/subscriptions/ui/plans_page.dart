import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/data/customer_repository.dart';
import '../../../core/stream_cubit.dart';
import '../../../core/weekdays.dart';
import '../../../core/widgets.dart';

typedef _PlansData = ({List<Subscription> subs, Map<String, Product> products, String cutoff});

/// Subscriptions with product names. Active plans first.
Stream<_PlansData> _plans(CustomerRepository repo) async* {
  final products = await repo.products().first;
  final cutoff = (await repo.settings().first).cutoff;
  yield* repo.subscriptions().map((subs) {
    final sorted = [...subs]..sort((a, b) => (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1));
    return (subs: sorted, products: products, cutoff: cutoff);
  });
}

class PlansPage extends StatelessWidget {
  const PlansPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StreamCubit<_PlansData>(() => _plans(getIt())),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My plans'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton.icon(
                onPressed: () => context.push('/catalogue'),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 14), shape: const StadiumBorder()),
              ),
            ),
          ],
        ),
        body: LoadableBuilder<_PlansData>(
          builder: (context, data) {
            if (data.subs.isEmpty) {
              return EmptyView(
                icon: Icons.repeat,
                message: 'No subscriptions yet.\nPick a product to get daily deliveries.',
                action: FilledButton(onPressed: () => context.push('/catalogue'), child: const Text('Browse products')),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final s in data.subs) _PlanTile(sub: s, product: data.products[s.productId]),
                const SizedBox(height: 4),
                InfoPill('Changes for tomorrow close at ${formatHHmm(data.cutoff)} tonight.', icon: Icons.schedule),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.sub, required this.product});

  final Subscription sub;
  final Product? product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = product?.name ?? sub.productId;
    return Opacity(
      opacity: sub.isActive ? 1 : 0.55,
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/plans/${sub.id}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ProductThumb(name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${sub.qty} × $name${product != null ? ' (${product!.unit})' : ''}', style: theme.textTheme.titleSmall),
                      Text(
                        sub.isActive
                            ? '${freqLabel(sub.freq.type, sub.freq.days)} · since ${formatIsoDate(sub.startDate)}'
                            : 'Cancelled${sub.endDate != null ? ' from ${formatIsoDate(sub.endDate!)}' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppTheme.riderMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
