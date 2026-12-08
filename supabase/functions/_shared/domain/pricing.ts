/**
 * Order pricing in integer paise. Pure.
 *
 * `unitPaise` on an item is the list price captured when the order was built.
 * Discounts are never baked into unitPaise; they go in `offerPaise` so the
 * customer can see "you saved ₹X" on the transaction.
 *
 *   line total = qty * unitPaise - offerPaise
 */

export type ItemSource = 'sub' | 'addon' | 'reward';

export interface OrderItem {
  productId: string;
  name: string;
  unit: string;
  qty: number;
  unitPaise: number;
  offerPaise: number;
  source: ItemSource;
  /** True for a product sold with a returnable bottle (addition, for bottle tracking). */
  returnable?: boolean;
}

/**
 * intro_price state for one customer at charge time.
 * WHY at charge time: the intro covers the first N *delivered* days. A skipped
 * or failed delivery must not use up an intro day, and we only know a day
 * was delivered when the rider marks it.
 */
export interface IntroPricing {
  offerId: string;
  /** Product of the customer's first subscription. */
  productId: string;
  unitPricePaise: number;
  days: number;
  /** Delivered days already charged at the intro price. */
  deliveredDays: number;
}

export interface PricedOrder {
  items: OrderItem[];
  totalPaise: number;
  /** Total discount across items (for the txn note). */
  offerPaise: number;
  /** True if this order used one intro day. */
  introApplied: boolean;
}

export function introStillActive(intro: IntroPricing | null | undefined): intro is IntroPricing {
  return !!intro && intro.deliveredDays < intro.days;
}

/** Prices items, applying the intro price to the first subscription's product. */
export function priceOrder(items: OrderItem[], intro?: IntroPricing | null): PricedOrder {
  const introOn = introStillActive(intro);
  let introApplied = false;

  const priced = items.map((item) => {
    let offerPaise = 0;
    if (introOn && item.source === 'sub' && item.productId === intro.productId) {
      offerPaise = item.qty * Math.max(0, item.unitPaise - intro.unitPricePaise);
      introApplied = true;
    }
    return { ...item, offerPaise };
  });

  const totalPaise = priced.reduce((sum, i) => sum + lineTotal(i), 0);
  const offerPaise = priced.reduce((sum, i) => sum + i.offerPaise, 0);
  return { items: priced, totalPaise, offerPaise, introApplied };
}

export function lineTotal(item: OrderItem): number {
  return item.qty * item.unitPaise - item.offerPaise;
}

/** Total at list price minus any stored offers (used before charge time, e.g. low-balance checks). */
export function orderTotal(items: OrderItem[]): number {
  return items.reduce((sum, i) => sum + lineTotal(i), 0);
}

/** "₹60.00" for notes written by the server. */
export function formatRupees(paise: number): string {
  const sign = paise < 0 ? '-' : '';
  const abs = Math.abs(paise);
  return `${sign}₹${Math.floor(abs / 100)}.${String(abs % 100).padStart(2, '0')}`;
}
