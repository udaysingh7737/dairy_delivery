import 'models/order.dart';
import 'supabase/config.dart';
import 'supabase/rows.dart';

/// Live reads shared by the apps. Each returns raw camelCase rows; the callers
/// parse them with the models. Row-level security decides what each user may
/// see, so these never need to repeat the security checks.
///
/// Realtime streams accept one filter, so the extra conditions (date, status)
/// are applied on the phone: the data sets are small (one rider's route, one
/// customer's month).
class Queries {
  /// The rider's route for [date] (one source of truth: orders, not a copy of stops).
  /// [date] should come from the server (the sync anchor), not the phone clock.
  Stream<List<Map<String, dynamic>>> riderRoute(String riderId, String date) =>
      liveRows('orders', eq: 'rider_id', eqValue: riderId).map((rows) => routeOnly(rows, date));

  /// Same query, once. Throws when offline instead of returning stale data.
  Future<List<Map<String, dynamic>>> riderRouteOnce(String riderId, String date) async {
    final rows = await supa.from('orders').select().eq('rider_id', riderId).eq('date', date);
    return routeOnly(rows.map(camelRow).toList(), date);
  }

  /// Filters and sorts a rider's orders down to the route for [date].
  static List<Map<String, dynamic>> routeOnly(List<Map<String, dynamic>> rows, String date) {
    final out = rows.where((r) => r['date'] == date && OrderStatus.routeStatuses.contains(r['status'])).toList();
    out.sort((a, b) => ((a['stopSeq'] as num?) ?? 0).compareTo((b['stopSeq'] as num?) ?? 0));
    return out;
  }

  /// Customer calendar: own orders in a date range.
  Stream<List<Map<String, dynamic>>> customerOrders(String uid, {required String from, required String to}) =>
      liveRows('orders', eq: 'uid', eqValue: uid).map((rows) {
        final out = rows.where((r) => (r['date'] as String).compareTo(from) >= 0 && (r['date'] as String).compareTo(to) <= 0).toList();
        out.sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
        return out;
      });

  Stream<List<Map<String, dynamic>>> walletTxns(String uid, {int limit = 50}) =>
      liveRows('wallet_txns', eq: 'uid', eqValue: uid, orderBy: 'created_at', descending: true, limit: limit);

  Stream<List<Map<String, dynamic>>> subscriptions(String uid) =>
      liveRows('subscriptions', eq: 'uid', eqValue: uid, orderBy: 'created_at', descending: true);

  /// Admin: orders waiting for a review decision, newest first.
  Stream<List<Map<String, dynamic>>> needsReview() =>
      liveRows('orders', eq: 'status', eqValue: OrderStatus.needsReview, orderBy: 'date', descending: true);

  /// Admin: complaints waiting to be resolved, newest first.
  Stream<List<Map<String, dynamic>>> openComplaints() =>
      liveRows('complaints', eq: 'status', eqValue: 'open', orderBy: 'created_at', descending: true);
}
