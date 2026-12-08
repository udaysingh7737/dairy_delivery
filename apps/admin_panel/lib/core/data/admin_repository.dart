import 'package:shared/shared.dart';

/// Every database READ the admin panel does, as typed live streams.
/// The admin panel never writes business data here: writes go through the
/// admin handlers (FunctionsClient), which check the role and write audit_logs.
/// An admin may read every table (row-level security), so these queries need no
/// extra filters for security. Where a sort or a second filter is needed we do
/// it in Dart instead (the data sets are small: one dairy's customers).
class AdminRepository {
  AdminRepository([Queries? queries]) : _queries = queries ?? Queries();

  final Queries _queries;

  /// Rows → models. [idKey] is the primary-key column holding the model's id.
  Stream<List<T>> _list<T>(
    Stream<List<Map<String, dynamic>>> rows,
    T Function(String id, Map<String, dynamic> data) parse, [
    String idKey = 'id',
  ]) => rows.map((l) => l.map((r) => parse(r[idKey] as String, r)).toList());

  Stream<T?> _one<T>(String table, String column, Object value, T Function(String id, Map<String, dynamic> data) parse) =>
      liveRow(table, column: column, value: value).map((r) => r == null ? null : parse(value as String, r));

  // ---------- catalogue / settings / offers ----------

  Stream<List<Product>> products() =>
      _list(liveRows('products'), Product.fromMap).map((l) => l..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)));

  Stream<OpsSettings> settings() => liveRow('settings', column: 'id', value: 'ops').map((r) => OpsSettings.fromMap(r ?? {}));

  Stream<List<Offer>> offers() =>
      _list(liveRows('offers'), Offer.fromMap).map((l) => l..sort((a, b) => b.startDate.compareTo(a.startDate)));

  Stream<List<OfferRedemption>> redemptions() => _list(liveRows('offer_redemptions'), OfferRedemption.fromMap);

  Stream<List<AuditLog>> recentAuditLogs({int limit = 30}) =>
      _list(liveRows('audit_logs', orderBy: 'created_at', descending: true, limit: limit), AuditLog.fromMap);

  // ---------- people ----------

  Stream<List<AppUser>> customers() =>
      _list(liveRows('users', eq: 'role', eqValue: 'customer'), AppUser.fromMap).map((l) => l..sort((a, b) => a.name.compareTo(b.name)));

  Stream<List<AppUser>> riders() =>
      _list(liveRows('users', eq: 'role', eqValue: 'rider'), AppUser.fromMap).map((l) => l..sort((a, b) => a.name.compareTo(b.name)));

  Stream<AppUser?> user(String uid) => _one('users', 'id', uid, AppUser.fromMap);

  Stream<List<DeliveryRoute>> routes() =>
      _list(liveRows('routes'), DeliveryRoute.fromMap).map((l) => l..sort((a, b) => a.name.compareTo(b.name)));

  // ---------- money ----------

  /// uid → balance, for every wallet (the customers list shows them all).
  Stream<Map<String, int>> walletBalances() => liveRows(
    'wallets',
    pk: ['uid'],
  ).map((rows) => {for (final r in rows) r['uid'] as String: Wallet.fromMap(r['uid'] as String, r).balancePaise});

  Stream<Wallet?> wallet(String uid) => _one('wallets', 'uid', uid, Wallet.fromMap);

  Stream<List<WalletTxn>> walletTxns(String uid, {int limit = 100}) =>
      _list(liveRows('wallet_txns', eq: 'uid', eqValue: uid, orderBy: 'created_at', descending: true, limit: limit), WalletTxn.fromMap);

  // ---------- subscriptions ----------

  /// Active subscriptions of everybody (for the customers list summary).
  Stream<List<Subscription>> activeSubscriptions() =>
      _list(liveRows('subscriptions', eq: 'status', eqValue: 'active'), Subscription.fromMap);

  Stream<List<Subscription>> subscriptionsOf(String uid) => _list(
    liveRows('subscriptions', eq: 'uid', eqValue: uid),
    Subscription.fromMap,
  ).map((l) => l..sort((a, b) => b.startDate.compareTo(a.startDate)));

  // ---------- orders ----------

  /// One source of truth: the same `orders` rows the rider and customer see.
  Stream<List<Order>> ordersOn(String date) => _list(liveRows('orders', eq: 'date', eqValue: date), Order.fromMap);

  Stream<List<Order>> ordersOfCustomer(String uid, {int limit = 60}) =>
      _list(liveRows('orders', eq: 'uid', eqValue: uid, orderBy: 'date', descending: true, limit: limit), Order.fromMap);

  Stream<List<Order>> needsReview() => _list(_queries.needsReview(), Order.fromMap);

  Stream<Demand?> demand(String date) => _one('demand', 'date', date, Demand.fromMap);

  Stream<List<Complaint>> openComplaints() => _list(_queries.openComplaints(), Complaint.fromMap);

  /// One-time (not live): every rider's orders over the last [days] days, for
  /// the rider leaderboard. A plain fetch, not a realtime stream — admin has
  /// full read access, and this is a trailing-window report, not a live view.
  Future<List<Order>> riderOrdersSince(String fromDate) async {
    final rows = await supa.from('orders').select().not('rider_id', 'is', null).gte('date', fromDate);
    return rows.map((r) => Order.fromMap(r['id'] as String, camelRow(r))).toList();
  }
}
