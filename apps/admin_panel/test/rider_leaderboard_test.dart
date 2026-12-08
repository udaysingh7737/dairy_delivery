import 'package:admin_panel/features/riders/rider_leaderboard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

const riderA = AppUser(uid: 'riderA', role: 'rider', name: 'Rider A', phone: '911');
const riderB = AppUser(uid: 'riderB', role: 'rider', name: 'Rider B', phone: '912');

int _n = 0;

Order stop(String riderId, String date, String status, {String? reason}) =>
    Order(id: '${date}_${riderId}_${_n++}', date: date, uid: 'c', customerName: 'c', riderId: riderId, status: status, reason: reason);

void main() {
  const today = '2026-12-10';

  test('on-time rate counts delivered and genuinely-not-delivered as attempted, missed as a miss', () {
    final orders = [
      stop('riderA', '2026-12-09', OrderStatus.delivered),
      stop('riderA', '2026-12-09', OrderStatus.notDelivered, reason: NotDeliveredReason.gateLocked),
      stop('riderA', '2026-12-08', OrderStatus.notDelivered, reason: NotDeliveredReason.missedDeliveryWindow),
    ];
    final stats = buildLeaderboard([riderA], orders, today);
    expect(stats.single.delivered, 1);
    expect(stats.single.notDelivered, 1);
    expect(stats.single.missed, 1);
    expect(stats.single.attempted, 3);
  });

  test('current streak breaks at the most recent missed day; best streak looks further back', () {
    final orders = [
      stop('riderA', '2026-12-09', OrderStatus.delivered), // on time
      stop('riderA', '2026-12-08', OrderStatus.notDelivered, reason: NotDeliveredReason.missedDeliveryWindow), // breaks it
      stop('riderA', '2026-12-07', OrderStatus.delivered),
      stop('riderA', '2026-12-06', OrderStatus.delivered),
    ];
    final s = buildLeaderboard([riderA], orders, today).single;
    expect(s.currentStreak, 1); // just the 9th
    expect(s.bestStreak, 2); // the 6th-7th run
  });

  test('today is excluded: the shift is not finished yet', () {
    final orders = [stop('riderA', today, OrderStatus.delivered)];
    final s = buildLeaderboard([riderA], orders, today).single;
    expect(s.currentStreak, 0);
  });

  test('ranked by on-time rate, best first', () {
    final orders = [
      stop('riderA', '2026-12-09', OrderStatus.notDelivered, reason: NotDeliveredReason.missedDeliveryWindow),
      stop('riderB', '2026-12-09', OrderStatus.delivered),
    ];
    final stats = buildLeaderboard([riderA, riderB], orders, today);
    expect(stats.first.rider.uid, 'riderB');
  });
}
