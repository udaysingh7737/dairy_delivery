import 'package:shared/shared.dart';

import '../../core/labels.dart';

/// One line of the customers table.
class CustomerRow {
  const CustomerRow({required this.user, required this.balancePaise, required this.subscriptionSummary});

  final AppUser user;
  final int balancePaise;

  /// e.g. "2 × Toned Milk (daily), 1 × Curd (Mon Thu)"; "No active subscription" if none.
  final String subscriptionSummary;

  /// Case-insensitive match on name, phone or address.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return user.name.toLowerCase().contains(q) ||
        user.phone.replaceAll(' ', '').contains(q.replaceAll(' ', '')) ||
        (user.address?.text.toLowerCase().contains(q) ?? false);
  }
}

String summarize(List<Subscription> subs, Map<String, Product> products) {
  if (subs.isEmpty) return 'No active subscription';
  return subs.map((s) => '${s.qty} × ${products[s.productId]?.name ?? s.productId} (${freqLabel(s.freq)})').join(', ');
}

List<CustomerRow> buildCustomerRows(
  List<AppUser> customers,
  Map<String, int> balances,
  List<Subscription> activeSubs,
  List<Product> products,
) {
  final byId = {for (final p in products) p.id: p};
  return [
    for (final c in customers)
      CustomerRow(
        user: c,
        balancePaise: balances[c.uid] ?? 0,
        subscriptionSummary: summarize(activeSubs.where((s) => s.uid == c.uid).toList(), byId),
      ),
  ];
}
