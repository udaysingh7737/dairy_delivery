import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

String statusLabel(String status) => switch (status) {
  OrderStatus.scheduled => 'To deliver',
  OrderStatus.delivered => 'Delivered',
  OrderStatus.notDelivered => 'Not delivered',
  OrderStatus.needsReview => 'Under review',
  OrderStatus.skipped => 'Skipped',
  OrderStatus.paused => 'Paused',
  OrderStatus.skippedLowBalance => 'Skipped',
  _ => status,
};

/// Status label as a tinted pill. On the dark theme "scheduled" uses a lighter blue so it stays readable.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.waiting = false});

  final String status;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      OrderStatus.scheduled => Colors.lightBlue.shade200,
      OrderStatus.delivered => AppTheme.riderDelivered,
      OrderStatus.notDelivered => AppTheme.riderNotDelivered,
      _ => AppTheme.statusColor(status),
    };
    return StatusPill(statusLabel(status), color: color, icon: waiting ? Icons.cloud_upload_outlined : null);
  }
}

/// The server's reason code for an event result, in rider words.
String whyLabel(String? why) => switch (why) {
  null => '',
  'online_before_lockout' || 'offline_verified' => 'Accepted',
  'already_delivered' => 'Already marked delivered',
  'order_not_open' => 'Order was not open (skipped or closed)',
  'order_not_found' => 'Order not found',
  'not_your_order' => 'Not on your route',
  'bad_reason' => 'Reason not allowed',
  'after_lockout' => 'Marked after the delivery window — sent to admin',
  'rebooted' => 'Phone restarted before sync — sent to admin',
  'gps_mismatch' => 'Phone time and GPS time disagree — sent to admin',
  'synced_too_late' => 'Synced too long after the shift — sent to admin',
  'anchor_invalid' || 'anchor_mismatch' => 'Shift check failed — sent to admin',
  _ => why,
};

/// The local state of a queued tap, in rider words.
String eventStateLabel(String state, String? outcome) => switch (state) {
  'locating' => 'Getting GPS…',
  'pending' => 'Waiting to sync',
  'rejected' => 'Rejected',
  _ => switch (outcome) {
    'delivered' => 'Delivered ✓',
    'not_delivered' => 'Not delivered ✓',
    'needs_review' => 'Under review',
    'ignored' => 'No change',
    _ => 'Synced',
  },
};
