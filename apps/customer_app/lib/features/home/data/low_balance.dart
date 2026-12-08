import 'package:shared/shared.dart';

/// Dart copy of functions/src/domain/schedule.ts `qtyOn` + `averageDailyCostPaise`.
/// Same formula as the server's 18:00 low-balance push, so the banner and the
/// push never disagree. Inputs are server data (subscriptions, product prices,
/// wallet balance, settings.lowBalanceDays); nothing is guessed on the device.

/// Qty in force on [date]: the latest qtyChange whose `from` <= date, else the base qty.
int qtyOn(Subscription sub, String date) {
  var qty = sub.qty;
  var latestFrom = '';
  for (final change in sub.qtyChanges) {
    if (change.from.compareTo(date) <= 0 && change.from.compareTo(latestFrom) >= 0) {
      qty = change.qty;
      latestFrom = change.from;
    }
  }
  return qty;
}

/// Average cost per calendar day in paise, rounded up.
/// Daily = 7 days/week, alternate = 3.5, weekdays = number of picked days.
int averageDailyCostPaise(List<Subscription> subs, Map<String, Product> products, String date) {
  var perWeek = 0.0;
  for (final sub in subs) {
    if (!sub.isActive) continue;
    if (sub.endDate != null && sub.endDate!.compareTo(date) <= 0) continue;
    final daysPerWeek = switch (sub.freq.type) {
      'daily' => 7.0,
      'alternate' => 3.5,
      _ => sub.freq.days.length.toDouble(),
    };
    perWeek += qtyOn(sub, date) * (products[sub.productId]?.pricePaise ?? 0) * daysPerWeek;
  }
  return (perWeek / 7).ceil();
}

/// Low when the balance can't cover [days] days of subscriptions.
/// No subscriptions → never low (nothing will be charged).
bool isLowBalance({required int balancePaise, required int dailyCostPaise, required int days}) =>
    dailyCostPaise > 0 && balancePaise < dailyCostPaise * days;
