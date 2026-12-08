import 'package:shared/shared.dart';

/// Dart copy of functions/src/domain/offers.ts `rechargeBonus`, used to show
/// the bonus on each amount chip before the customer taps Pay. The server
/// repeats the same check in createRechargeOrder and its answer is what is
/// credited; this is only the preview.
class BonusPreview {
  const BonusPreview({required this.offerId, required this.title, required this.bonusPaise});

  final String offerId;
  final String title;
  final int bonusPaise;
}

BonusPreview? rechargeBonus({
  required List<Offer> offers,
  required int amountPaise,
  required String today,
  required Map<String, int> redemptions, // offerId → times used
  required bool isNewCustomer,
}) {
  BonusPreview? best;
  for (final offer in offers) {
    final live = offer.active && offer.startDate.compareTo(today) <= 0 && today.compareTo(offer.endDate) <= 0;
    if (offer.type != 'recharge_bonus' || !live) continue;
    if (amountPaise < (offer.params['minRechargePaise'] ?? 0)) continue;
    if (offer.newCustomersOnly && !isNewCustomer) continue;
    if (offer.perCustomerLimit > 0 && (redemptions[offer.id] ?? 0) >= offer.perCustomerLimit) continue;
    final bonus = offer.params['bonusPaise'] ?? 0;
    if (bonus > 0 && (best == null || bonus > best.bonusPaise)) {
      best = BonusPreview(offerId: offer.id, title: offer.title, bonusPaise: bonus);
    }
  }
  return best;
}
