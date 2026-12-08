import 'package:admin_panel/features/riders/riders_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

AppUser customer(String uid, String route, int? seq) =>
    AppUser(uid: uid, role: 'customer', name: uid, phone: '', routeId: route, stopSeq: seq);

void main() {
  test('customers of a route are listed in stop order', () {
    final data = buildRidersData(
      [const DeliveryRoute(id: 'route_a', name: 'Route A', riderId: 'r1')],
      [const AppUser(uid: 'r1', role: 'rider', name: 'Vikram', phone: '+919000000011')],
      [customer('c', 'route_a', 3), customer('a', 'route_a', 1), customer('x', 'route_b', 1), customer('b', 'route_a', null)],
    );
    expect(data.routes.single.customers.map((c) => c.uid), ['a', 'c', 'b']); // unnumbered last
    expect(data.routes.single.rider?.name, 'Vikram');
    expect(data.unassignedRiders, isEmpty);
  });

  test('moving one stop renumbers only the customers whose number changes', () {
    final route = [customer('a', 'r', 1), customer('b', 'r', 2), customer('c', 'r', 3), customer('d', 'r', 4)];
    // drag "d" (index 3) to the top
    final ordered = moved(route, 3, 0);
    expect(ordered.map((c) => c.uid), ['d', 'a', 'b', 'c']);
    expect(stopChanges(ordered).map((c) => '${c.uid}${c.stopSeq}'), ['d1', 'a2', 'b3', 'c4']);
    // drag "a" one place down: Flutter reports newIndex 2 for "after b"
    final swapped = moved(route, 0, 2);
    expect(swapped.map((c) => c.uid), ['b', 'a', 'c', 'd']);
    expect(stopChanges(swapped).map((c) => '${c.uid}${c.stopSeq}'), ['b1', 'a2']);
    // dropping it back where it was changes nothing
    expect(stopChanges(moved(route, 1, 1)), isEmpty);
  });

  test('gaps and duplicates are normalised to 1..n', () {
    final route = [customer('a', 'r', 2), customer('b', 'r', 2), customer('c', 'r', 7)];
    expect(stopChanges(route).map((c) => '${c.uid}${c.stopSeq}'), ['a1', 'c3']);
  });

  test('route ids come from the name', () {
    expect(routeIdFromName('Route C — Dwarka'), 'route_c_dwarka');
    expect(routeIdFromName('  Old Town '), 'route_old_town');
    expect(routeIdFromName('!!!'), '');
  });
}
