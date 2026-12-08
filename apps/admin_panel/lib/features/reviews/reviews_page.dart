import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/data/admin_repository.dart';
import '../../core/labels.dart';
import '../../core/page.dart';
import '../../core/stream_cubit.dart';
import '../customers/proof_dialog.dart';
import 'resolve_dialog.dart';

/// Deliveries the server would not accept on its own, e.g. a rider tapped
/// Delivered offline and synced after the 07:00 lockout and the phone's clock
/// could not be verified. Nothing is charged until an admin decides.
class ReviewsPage extends StatelessWidget {
  const ReviewsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => StreamCubit<List<Order>>(getIt<AdminRepository>().needsReview),
    child: AdminPage(
      title: 'Needs review',
      subtitle: 'Late or unverifiable rider taps. No charge is made until you decide.',
      child: LoadableBuilder<List<Order>>(
        builder: (context, orders) => orders.isEmpty
            ? const Center(child: Text('Nothing is waiting for review.'))
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: orders.length,
                itemBuilder: (_, i) => _ReviewCard(order: orders[i]),
              ),
      ),
    ),
  );
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final review = order.review;
    final claim = review == null
        ? 'Unknown'
        : review.action == 'delivered'
        ? 'Delivered'
        : 'Not delivered (${NotDeliveredReason.label(review.reason ?? '')})';
    final proof = order.proof;
    String time(int? ms) => ms == null ? '—' : formatIstDateTime(DateTime.fromMillisecondsSinceEpoch(ms));
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('${order.customerName} — ${formatIsoDate(order.date)}', style: theme.textTheme.titleMedium)),
                Pill(statusLabel(order.status), color: statusColor(order.status)),
              ],
            ),
            Text('${order.address?.text ?? ''}  ·  ${order.routeId ?? 'no route'}', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Text(order.items.map((i) => '${i.qty} × ${i.name}').join(', ')),
            const SizedBox(height: 8),
            Text('Rider says: $claim', style: const TextStyle(fontWeight: FontWeight.w600)),
            if (review != null) Text('Why it needs review: ${reviewWhyLabel(review.why)}'),
            if (proof != null) ...[
              Text(
                'GPS fix time: ${time(proof.gpsTimeMs)}   ·   estimated tap time: ${time(proof.estTimeMs)}',
                style: theme.textTheme.bodySmall,
              ),
              TextButton.icon(
                onPressed: () => showProofDialog(context, order),
                icon: const Icon(Icons.photo_outlined, size: 18),
                label: Text(proof.photoUrl == null ? 'View GPS' : 'View photo and GPS'),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => ResolveDialog(order: order, delivered: true),
                  ),
                  icon: const Icon(Icons.check),
                  label: Text('Delivered — charge ${formatPaise(order.totalPaise)}'),
                ),
                OutlinedButton.icon(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => ResolveDialog(order: order, delivered: false),
                  ),
                  icon: const Icon(Icons.close),
                  label: const Text('Not delivered — no charge'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
