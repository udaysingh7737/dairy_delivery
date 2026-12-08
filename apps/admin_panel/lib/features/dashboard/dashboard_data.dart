import 'package:shared/shared.dart';

/// Counts for one route (or the "No route" bucket) on one day.
class RouteTally {
  RouteTally({required this.routeId, required this.name});

  final String? routeId;
  final String name;
  int delivered = 0;
  int pending = 0; // still 'scheduled': not marked by the rider yet
  int notDelivered = 0;
  int needsReview = 0;

  /// Stops the rider is responsible for today.
  int get total => delivered + pending + notDelivered + needsReview;
}

class DashboardData {
  DashboardData({required this.routes, required this.skipped, required this.collectedPaise});

  final List<RouteTally> routes;

  /// Skipped / paused / skipped for low balance: not on any rider's route.
  final int skipped;

  /// Sum of delivered orders' totals today.
  final int collectedPaise;

  int get delivered => routes.fold(0, (s, r) => s + r.delivered);
  int get pending => routes.fold(0, (s, r) => s + r.pending);
  int get notDelivered => routes.fold(0, (s, r) => s + r.notDelivered);
  int get needsReview => routes.fold(0, (s, r) => s + r.needsReview);
  int get total => delivered + pending + notDelivered + needsReview;

  /// Share of today's stops that ended in a delivery, as a whole percent.
  /// Integer maths only (no doubles); an empty day counts as 0.
  int get completionPercent => total == 0 ? 0 : delivered * 100 ~/ total;
}

/// Today's `orders` grouped by route. Same documents the riders work from,
/// so the numbers here can never disagree with what the riders see.
DashboardData buildDashboard(List<Order> orders, List<DeliveryRoute> routes) {
  final byRoute = {for (final r in routes) r.id: RouteTally(routeId: r.id, name: r.name)};
  final unassigned = RouteTally(routeId: null, name: 'No route');
  var skipped = 0;
  var collected = 0;

  for (final o in orders) {
    if (!OrderStatus.routeStatuses.contains(o.status)) {
      skipped++;
      continue;
    }
    final tally = byRoute[o.routeId] ?? unassigned;
    switch (o.status) {
      case OrderStatus.delivered:
        tally.delivered++;
        collected += o.totalPaise;
      case OrderStatus.scheduled:
        tally.pending++;
      case OrderStatus.notDelivered:
        tally.notDelivered++;
      case OrderStatus.needsReview:
        tally.needsReview++;
    }
  }
  return DashboardData(routes: [...byRoute.values, if (unassigned.total > 0) unassigned], skipped: skipped, collectedPaise: collected);
}
