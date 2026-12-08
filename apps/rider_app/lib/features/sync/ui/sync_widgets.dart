import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/db/rider_db.dart';

/// Always-visible chip in the app bar: "N waiting" (butter) or "Synced" (green).
/// N = taps the server has not confirmed yet. Tapping it opens the sync queue.
class SyncChip extends StatelessWidget {
  const SyncChip({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
    stream: getIt<RiderDb>().watchWaitingCount(),
    builder: (context, snap) {
      final waiting = snap.data ?? 0;
      final fg = waiting > 0 ? AppTheme.butter : const Color(0xFF86EFAC);
      final bg = waiting > 0 ? const Color(0xFF3A2A07) : const Color(0xFF14301F);
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Material(
          color: bg,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => context.push('/sync'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(waiting > 0 ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Text(waiting > 0 ? '$waiting waiting' : 'Synced', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg)),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
