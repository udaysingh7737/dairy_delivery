/**
 * Offer eligibility and limits. Pure: callers pass in the counts they read.
 */
import { IsoDate } from './time.ts';

export type OfferType = 'recharge_bonus' | 'intro_price';

export interface Offer {
  id: string;
  type: OfferType;
  title: string;
  /** recharge_bonus: {minRechargePaise, bonusPaise}; intro_price: {days, unitPricePaise} */
  params: Record<string, number>;
  newCustomersOnly: boolean;
  startDate: IsoDate;
  endDate: IsoDate;
  /** 0 means unlimited. */
  perCustomerLimit: number;
  active: boolean;
}

export function isOfferLive(offer: Offer, date: IsoDate): boolean {
  return offer.active && offer.startDate <= date && date <= offer.endDate;
}

/** Has the customer still got uses left, and are they allowed this offer at all? */
export function canRedeem(offer: Offer, timesRedeemed: number, isNewCustomer: boolean): boolean {
  if (offer.newCustomersOnly && !isNewCustomer) return false;
  if (offer.perCustomerLimit > 0 && timesRedeemed >= offer.perCustomerLimit) return false;
  return true;
}

export interface RechargeBonus {
  offerId: string;
  title: string;
  bonusPaise: number;
}

/**
 * Best recharge bonus for this amount, or null.
 * Shown to the customer BEFORE they pay, and credited after verification.
 */
export function rechargeBonus(args: {
  offers: Offer[];
  amountPaise: number;
  date: IsoDate;
  redemptions: Record<string, number>; // offerId -> times used
  isNewCustomer: boolean;
}): RechargeBonus | null {
  let best: RechargeBonus | null = null;
  for (const offer of args.offers) {
    if (offer.type !== 'recharge_bonus' || !isOfferLive(offer, args.date)) continue;
    if (args.amountPaise < (offer.params.minRechargePaise ?? 0)) continue;
    if (!canRedeem(offer, args.redemptions[offer.id] ?? 0, args.isNewCustomer)) continue;
    const bonusPaise = offer.params.bonusPaise ?? 0;
    if (bonusPaise > 0 && (!best || bonusPaise > best.bonusPaise)) {
      best = { offerId: offer.id, title: offer.title, bonusPaise };
    }
  }
  return best;
}

/** The live intro_price offer, if any. */
export function liveIntroOffer(offers: Offer[], date: IsoDate): Offer | null {
  return offers.find((o) => o.type === 'intro_price' && isOfferLive(o, date)) ?? null;
}

/**
 * intro_price is for genuinely new households only.
 * Abuse guard: one per normalized address and one per device, so the same
 * family can't re-register with a new phone number to get it again.
 */
export function introEligible(args: {
  isFirstSubscription: boolean;
  addressAlreadyUsed: boolean;
  deviceAlreadyUsed: boolean;
}): boolean {
  return args.isFirstSubscription && !args.addressAlreadyUsed && !args.deviceAlreadyUsed;
}

/** "Flat 4B, Green Park!" and "flat 4-b green park" map to the same key. */
export function normalizeAddress(text: string): string {
  return text.toLowerCase().replace(/[^a-z0-9]/g, '');
}
