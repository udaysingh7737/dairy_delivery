import 'package:shared/shared.dart';

/// One rider's on-time delivery record over the trailing window.
class RiderStats {
  const RiderStats({required this.rider, required this.delivered, required this.notDelivered, required this.missed, required this.currentStreak, required this.bestStreak});

  final AppUser rider;
  final int delivered;
  final int notDelivered;
  final int missed; // missed_delivery_window: the rider never showed up

  /// Consecutive days, most recent first, with zero missed_delivery_window
  /// stops (the only outcome purely on the rider, not the customer).
  final int currentStreak;
  final int bestStreak;

  int get attempted => delivered + notDelivered + missed;
  double get onTimeRate => attempted == 0 ? 1 : (delivered + notDelivered) / attempted;
}

/// Builds the leaderboard from a trailing window of orders (admin has full
/// read access; this is a plain report, not a live view — see AdminRepository.riderOrdersSince).
List<RiderStats> buildLeaderboard(List<AppUser> riders, List<Order> orders, String today) {
  final byRider = <String, List<Order>>{};
  for (final o in orders) {
    final riderId = o.riderId;
    if (riderId != null) byRider.putIfAbsent(riderId, () => []).add(o);
  }

  final stats = <RiderStats>[];
  for (final rider in riders) {
    final own = byRider[rider.uid] ?? const <Order>[];
    final delivered = own.where((o) => o.status == OrderStatus.delivered).length;
    final notDelivered = own.where((o) => o.status == OrderStatus.notDelivered).length;
    final missed = own.where((o) => o.status == OrderStatus.notDelivered && o.reason == NotDeliveredReason.missedDeliveryWindow).length;

    // Days with at least one stop, newest first, excluding today (not yet finished).
    final byDate = <String, List<Order>>{};
    for (final o in own) {
      if (o.date.compareTo(today) < 0) byDate.putIfAbsent(o.date, () => []).add(o);
    }
    final days = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    bool dayOnTime(String date) => byDate[date]!.every((o) => o.reason != NotDeliveredReason.missedDeliveryWindow);

    var current = 0;
    for (final d in days) {
      if (!dayOnTime(d)) break;
      current++;
    }
    var best = 0, run = 0;
    for (final d in days) {
      run = dayOnTime(d) ? run + 1 : 0;
      if (run > best) best = run;
    }

    stats.add(RiderStats(rider: rider, delivered: delivered, notDelivered: notDelivered - missed, missed: missed, currentStreak: current, bestStreak: best));
  }
  return stats..sort((a, b) => b.onTimeRate.compareTo(a.onTimeRate));
}
