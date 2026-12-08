import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/data/customer_repository.dart';
import '../../../core/stream_cubit.dart';
import '../../../core/widgets.dart';
import '../../addon/ui/add_on_sheet.dart';

/// Products a customer can buy: active only, in the admin's sort order.
Stream<List<Product>> activeProducts(CustomerRepository repo) =>
    repo.products().map((all) => all.values.where((p) => p.active).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)));

class CataloguePage extends StatelessWidget {
  const CataloguePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StreamCubit<List<Product>>(() => activeProducts(getIt())),
      child: Scaffold(
        appBar: AppBar(title: const Text('Products')),
        body: LoadableBuilder<List<Product>>(
          builder: (context, products) {
            if (products.isEmpty) {
              return const EmptyView(icon: Icons.storefront_outlined, message: 'No products available right now.');
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _ProductTile(product: products[i]),
            );
          },
        ),
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Same bold button label as everywhere, a touch smaller so "Add to tomorrow" stays on one line.
    final buttonText = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProductThumb(product.name, size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: formatPaise(product.pricePaise), style: AppTheme.price(theme.textTheme.bodyLarge)),
                            TextSpan(text: ' / ${product.unit}', style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.mutedText)),
                          ],
                        ),
                      ),
                      if (product.returnableBottle) ...[const SizedBox(height: 6), InfoPill('Returnable bottle', icon: Icons.replay_outlined)],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showAddOnSheet(context, product),
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), textStyle: buttonText, padding: const EdgeInsets.symmetric(horizontal: 8)),
                    label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Add to tomorrow')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => context.push('/subscribe?product=${product.id}'),
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 46), textStyle: buttonText),
                    child: const Text('Subscribe'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
