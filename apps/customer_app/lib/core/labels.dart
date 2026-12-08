import 'package:shared/shared.dart';

/// Human text for order statuses and streak milestones.

String statusLabel(String status) => switch (status) {
  OrderStatus.scheduled => 'Scheduled',
  OrderStatus.skipped => 'Skipped',
  OrderStatus.paused => 'Paused',
  OrderStatus.skippedLowBalance => 'Skipped — low balance',
  OrderStatus.delivered => 'Delivered',
  OrderStatus.notDelivered => 'Not delivered',
  OrderStatus.needsReview => 'Under review',
  _ => status,
};

/// What each milestone gives (CLAUDE.md "Streaks").
String milestoneReward(int milestone) => switch (milestone) {
  7 => '7-day badge',
  30 => 'Free curd with your next order',
  90 => '₹100 wallet credit',
  _ => 'Reward',
};
