import 'package:shared/shared.dart';

/// Every database READ the customer app makes, for the signed-in customer, as live streams.
///
/// Reads only: business data is written by the Edge Functions (see FunctionsClient).
/// Row-level security already limits every table to this customer's own rows,
/// so the queries only narrow things down for the screens.
class CustomerRepository {
  CustomerRepository({Queries? queries}) : _queries = queries ?? Queries();

  final Queries _queries;

  /// Only called behind the auth guard, so there is always a user.
  String get uid => supa.auth.currentUser!.id;
  String get phone => supa.auth.currentUser?.phone ?? '';

  Stream<AppUser?> user() => liveRow('users', column: 'id', value: uid).map((r) => r == null ? null : AppUser.fromMap(uid, r));

  Stream<Wallet> wallet() =>
      liveRow('wallets', column: 'uid', value: uid).map((r) => r == null ? Wallet(uid: uid, balancePaise: 0) : Wallet.fromMap(uid, r));

  Stream<Streak> streak() => liveRow('streaks', column: 'uid', value: uid).map((r) => r == null ? const Streak() : Streak.fromMap(r));

  /// The customer's order for one day; null when nothing is scheduled.
  Stream<Order?> orderOn(String date) => liveRows('orders', eq: 'uid', eqValue: uid).map((rows) {
    final match = rows.where((r) => r['date'] == date);
    return match.isEmpty ? null : Order.fromMap(match.first['id'] as String, match.first);
  });

  Stream<List<Order>> ordersBetween(String from, String to) =>
      _queries.customerOrders(uid, from: from, to: to).map((rows) => rows.map((r) => Order.fromMap(r['id'] as String, r)).toList());

  Stream<List<Subscription>> subscriptions() =>
      _queries.subscriptions(uid).map((rows) => rows.map((r) => Subscription.fromMap(r['id'] as String, r)).toList());

  Stream<Subscription?> subscription(String id) =>
      liveRow('subscriptions', column: 'id', value: id).map((r) => r == null ? null : Subscription.fromMap(id, r));

  /// All products, including inactive ones (needed to price old subscriptions).
  /// The catalogue filters out inactive products itself.
  Stream<Map<String, Product>> products() =>
      liveRows('products').map((rows) => {for (final r in rows) r['id'] as String: Product.fromMap(r['id'] as String, r)});

  Stream<OpsSettings> settings() =>
      liveRow('settings', column: 'id', value: 'ops').map((r) => r == null ? const OpsSettings() : OpsSettings.fromMap(r));

  Stream<List<Offer>> offers() => liveRows('offers').map((rows) => rows.map((r) => Offer.fromMap(r['id'] as String, r)).toList());

  /// How many times this customer used each offer (offerId → count).
  Stream<Map<String, int>> redemptions() => liveRows('offer_redemptions', eq: 'uid', eqValue: uid).map((rows) {
    final all = rows.map((r) => OfferRedemption.fromMap(r['id'] as String, r));
    return {for (final r in all) r.offerId: r.count};
  });

  Stream<List<WalletTxn>> walletTxns({int limit = 50}) =>
      _queries.walletTxns(uid, limit: limit).map((rows) => rows.map((r) => WalletTxn.fromMap(r['id'] as String, r)).toList());

  /// The complaint on one order, if the customer has raised one.
  Stream<Complaint?> complaintOn(String orderId) =>
      liveRow('complaints', column: 'id', value: orderId).map((r) => r == null ? null : Complaint.fromMap(orderId, r));

  Stream<List<Reward>> rewards() => liveRows(
    'rewards',
    eq: 'uid',
    eqValue: uid,
  ).map((rows) => rows.map((r) => Reward.fromMap(r['id'] as String, r)).toList()..sort((a, b) => a.milestone.compareTo(b.milestone)));
}
