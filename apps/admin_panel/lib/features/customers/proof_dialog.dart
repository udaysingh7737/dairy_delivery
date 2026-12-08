import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

/// Delivery proof for one order: the rider's photo (a Cloudinary URL), GPS
/// position and the times the app recorded.
Future<void> showProofDialog(BuildContext context, Order order) => showDialog<void>(
  context: context,
  builder: (context) {
    final proof = order.proof!;
    String time(int? ms) => ms == null ? '—' : formatIstDateTime(DateTime.fromMillisecondsSinceEpoch(ms));
    return AlertDialog(
      title: Text('${order.customerName} — ${formatIsoDate(order.date)}'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (proof.photoUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  proof.photoUrl!,
                  height: 320,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) =>
                      progress == null ? child : const SizedBox(height: 320, child: Center(child: CircularProgressIndicator())),
                  errorBuilder: (_, _, _) => const SizedBox(height: 120, child: Center(child: Text('Photo could not be loaded.'))),
                ),
              )
            else
              const Text('No photo was taken for this delivery.'),
            const SizedBox(height: 12),
            Text('GPS: ${proof.lat == null ? 'not captured' : '${proof.lat!.toStringAsFixed(5)}, ${proof.lng!.toStringAsFixed(5)}'}'),
            Text('GPS fix time: ${time(proof.gpsTimeMs)}'),
            Text('Estimated tap time (server-verified): ${time(proof.estTimeMs)}'),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    );
  },
);
