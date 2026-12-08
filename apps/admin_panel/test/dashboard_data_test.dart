import 'package:admin_panel/features/dashboard/dashboard_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

Order order(String id, String status, {String? routeId = 'route_a', int total = 6000}) =>
    Order(id: id, date: '2026-12-07', uid: id, customerName: id, routeId: routeId, status: status, totalPaise: total);

void main() {
  const routes = [DeliveryRoute(id: 'route_a', name: 'Route A'), DeliveryRoute(id: 'route_b', name: 'Route B')];

  test('counts per route and overall', () {
    final d = buildDashboard([
      order('1', OrderStatus.delivered),
      order('2', OrderStatus.delivered, total: 8000),
      order('3', OrderStatus.scheduled),
      order('4', OrderStatus.notDelivered),
      order('5', OrderStatus.needsReview),
      order('6', OrderStatus.scheduled, routeId: 'route_b'),
      order('7', OrderStatus.skipped),
      order('8', OrderStatus.paused),
      order('9', OrderStatus.skippedLowBalance),
    ], routes);

    final a = d.routes.firstWhere((r) => r.routeId == 'route_a');
    expect((a.delivered, a.pending, a.notDelivered, a.needsReview, a.total), (2, 1, 1, 1, 5));
    final b = d.routes.firstWhere((r) => r.routeId == 'route_b');
    expect((b.pending, b.total), (1, 1));
    expect(d.skipped, 3);
    expect(d.total, 6);
    expect(d.collectedPaise, 14000);
    expect(d.completionPercent, 33); // 2 of 6, integer maths
  });

  test('orders without a known route go to a "No route" row; empty day is 0%', () {
    final d = buildDashboard([order('1', OrderStatus.scheduled, routeId: null)], routes);
    expect(d.routes.last.name, 'No route');
    expect(buildDashboard([], routes).completionPercent, 0);
    expect(buildDashboard([], routes).routes.length, 2);
  });
}
