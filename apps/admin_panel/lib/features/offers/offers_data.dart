import 'package:shared/shared.dart';

enum OfferStatus { off, scheduled, live, ended }

/// Off wins over the dates: switching an offer off must stop it right away.
/// Dates are inclusive IST business dates ('YYYY-MM-DD' compares correctly as text).
OfferStatus offerStatus(Offer o, String today) {
  if (!o.active) return OfferStatus.off;
  if (today.compareTo(o.startDate) < 0) return OfferStatus.scheduled;
  if (today.compareTo(o.endDate) > 0) return OfferStatus.ended;
  return OfferStatus.live;
}

String offerTypeLabel(String type) => switch (type) {
  'recharge_bonus' => 'Recharge bonus',
  'intro_price' => 'Intro price',
  _ => type,
};

/// What the offer does, in one line.
String offerTerms(Offer o) {
  final base = switch (o.type) {
    'recharge_bonus' =>
      'Recharge ${formatPaiseShort(o.param('minRechargePaise'))} or more → ${formatPaiseShort(o.param('bonusPaise'))} bonus',
    'intro_price' => '${formatPaiseShort(o.param('unitPricePaise'))} per unit for the first ${o.param('days')} delivered days',
    _ => o.type,
  };
  return [
    base,
    if (o.newCustomersOnly) 'new customers only',
    if (o.perCustomerLimit > 0) 'max ${o.perCustomerLimit} per customer',
  ].join(' · ');
}

class OfferRow {
  const OfferRow({required this.offer, required this.status, required this.uses, required this.customers, required this.discountPaise});

  final Offer offer;
  final OfferStatus status;

  /// Times redeemed (sum of the per-customer counts), customers who used it,
  /// and the discount/bonus money given away in paise.
  final int uses;
  final int customers;
  final int discountPaise;
}

List<OfferRow> buildOfferRows(List<Offer> offers, List<OfferRedemption> redemptions, String today) => [
  for (final o in offers)
    () {
      final mine = redemptions.where((r) => r.offerId == o.id).toList();
      return OfferRow(
        offer: o,
        status: offerStatus(o, today),
        uses: mine.fold(0, (s, r) => s + r.count),
        customers: mine.length,
        discountPaise: mine.fold(0, (s, r) => s + r.totalDiscountPaise),
      );
    }(),
];
