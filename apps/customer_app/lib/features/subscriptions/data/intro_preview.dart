import 'package:shared/shared.dart';

/// What the intro offer would save, shown BEFORE the customer confirms.
///
/// This is only a preview. The server makes the real decision in
/// createSubscription, because only it can check the abuse guard (one intro
/// per household address and per phone). The app shows the server's
/// `introApplied` answer after the subscription is created.
class IntroPreview {
  const IntroPreview({required this.offer, required this.days, required this.unitPricePaise, required this.savingPaise});

  final Offer offer;
  final int days;
  final int unitPricePaise;
  final int savingPaise;
}

/// The live intro_price offer, if the customer has never subscribed before.
IntroPreview? introPreview({
  required List<Offer> offers,
  required bool hasAnySubscription,
  required Product product,
  required int qty,
  required String today,
}) {
  if (hasAnySubscription) return null; // first subscription only
  for (final offer in offers) {
    final live =
        offer.type == 'intro_price' && offer.active && offer.startDate.compareTo(today) <= 0 && today.compareTo(offer.endDate) <= 0;
    if (!live) continue;
    final days = offer.params['days'] ?? 0;
    final unitPrice = offer.params['unitPricePaise'] ?? 0;
    final perUnitSaving = product.pricePaise > unitPrice ? product.pricePaise - unitPrice : 0;
    return IntroPreview(offer: offer, days: days, unitPricePaise: unitPrice, savingPaise: perUnitSaving * qty * days);
  }
  return null;
}
