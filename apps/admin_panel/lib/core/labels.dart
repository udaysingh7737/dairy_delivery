import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

/// Human text and colours for statuses, so every page says the same thing.

String statusLabel(String status) => switch (status) {
  OrderStatus.scheduled => 'Scheduled',
  OrderStatus.skipped => 'Skipped',
  OrderStatus.paused => 'Paused',
  OrderStatus.skippedLowBalance => 'Skipped — low balance',
  OrderStatus.delivered => 'Delivered',
  OrderStatus.notDelivered => 'Not delivered',
  OrderStatus.needsReview => 'Needs review',
  _ => status,
};

Color statusColor(String status) => status == OrderStatus.skippedLowBalance ? Colors.orange.shade800 : AppTheme.statusColor(status);

const weekdayNames = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};

String freqLabel(Freq f) => switch (f.type) {
  'daily' => 'daily',
  'alternate' => 'alternate days',
  'weekdays' => f.days.map((d) => weekdayNames[d]).join(' '),
  _ => f.type,
};

String txnKindLabel(String kind) => switch (kind) {
  'recharge' => 'Recharge',
  'bonus' => 'Bonus',
  'delivery' => 'Delivery',
  'manual' => 'Manual adjustment',
  'reward' => 'Reward',
  'refund' => 'Refund',
  _ => kind,
};

/// Why the server sent a late/offline event to review (functions/src/domain/lockout.ts).
String reviewWhyLabel(String why) => switch (why) {
  'after_lockout' => 'Tapped after the delivery window closed',
  'rebooted' => 'Phone restarted before syncing, so its clock could not be trusted',
  'gps_mismatch' => 'GPS time and estimated tap time disagree by more than 2 minutes',
  'synced_too_late' => 'Synced more than 6 hours after the shift started',
  'anchor_invalid' || 'anchor_mismatch' => 'The shift time check was missing or invalid',
  _ => why,
};
