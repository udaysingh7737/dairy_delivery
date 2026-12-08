/**
 * Order materializer: turns subscriptions into orders ('{date}_{uid}').
 *
 * One order per customer per day, merging all their subscriptions plus any
 * add-ons and reward items. The rider route, demand and the customer calendar
 * all read this table, so this is the single place a day's order is built.
 *
 * Safe to call any number of times (tick runs every 5 minutes, and the API
 * calls it right after a change so the customer sees it immediately).
 */
import { firstEditableDate } from '../domain/cutoff.ts';
import { OrderItem, orderTotal } from '../domain/pricing.ts';
import { subscriptionDay, SubscriptionData } from '../domain/schedule.ts';
import { IsoDate } from '../domain/time.ts';
import { OpsSettings, OrderDoc, orderIdFor, OUTCOME_STATUSES, ProductDoc, RouteDoc } from '../types.ts';
import { json, Sql, Tx } from './db.ts';
import { getSettings } from './settings.ts';

/** Product given for the 30-day streak reward (seeded with this id). */
export const REWARD_PRODUCT_ID = 'curd';

export interface MaterializeContext {
  nowMs: number;
  settings: OpsSettings;
  products: Map<string, ProductDoc>;
  routes: Map<string, RouteDoc>;
}

/** Loads the small reference tables once, so a tick over many users is cheap. */
export async function loadContext(q: Sql, nowMs = Date.now()): Promise<MaterializeContext> {
  const [settings, products, routes] = await Promise.all([getSettings(q), q`select * from products`, q`select * from routes`]);
  return {
    nowMs,
    settings,
    products: new Map(products.map((p) => [p.id as string, p as unknown as ProductDoc])),
    routes: new Map(routes.map((r) => [r.id as string, r as unknown as RouteDoc])),
  };
}

export type MaterializeResult = 'created' | 'updated' | 'deleted' | 'unchanged' | 'frozen' | 'none';

export function itemFor(productId: string, product: ProductDoc, qty: number, source: OrderItem['source']): OrderItem {
  return {
    productId,
    name: product.name,
    unit: product.unit,
    qty,
    // Reward items are free; everything else is captured at today's list price.
    unitPaise: source === 'reward' ? 0 : product.pricePaise,
    offerPaise: 0,
    source,
    returnable: product.returnableBottle,
  };
}

export function materializeOrder(q: Sql, uid: string, date: IsoDate, ctx: MaterializeContext): Promise<MaterializeResult> {
  const orderId = orderIdFor(date, uid);
  return q.begin(async (tx) => {
    // One materialization per customer at a time (tick and an API call can overlap).
    await tx`select pg_advisory_xact_lock(hashtext(${`materialize:${uid}`}))`;

    const [user] = await tx`select role, name, address, instructions, route_id, stop_seq from users where id = ${uid}`;
    const subs = await tx`select product_id, qty, freq, start_date, pauses, skips, qty_changes, status, end_date, uid from subscriptions where uid = ${uid}`;
    const [existingRow] = await tx`select * from orders where id = ${orderId}`;
    const [reward] = await tx`select order_id from rewards where id = ${`${uid}_30`}`;
    const existing = (existingRow as unknown as OrderDoc | undefined) ?? null;

    // Frozen: once a day is past cutoff (or locked, or has an outcome) nothing
    // the customer or admin does may change it. The demand is already sent.
    if (existing) {
      const pastCutoff = date < firstEditableDate(ctx.nowMs, ctx.settings.cutoff);
      if (existing.locked || pastCutoff || OUTCOME_STATUSES.includes(existing.status)) return 'frozen';
    }

    if (!user || user.role !== 'customer') return 'none';

    // 1. Subscription items for this date (same product from two subs is merged).
    const qtyByProduct = new Map<string, number>();
    const planStatuses: string[] = [];
    for (const sub of subs) {
      const plan = subscriptionDay(sub as unknown as SubscriptionData, date);
      if (!plan) continue;
      planStatuses.push(plan.status);
      if (plan.status === 'scheduled') {
        const productId = sub.productId as string;
        qtyByProduct.set(productId, (qtyByProduct.get(productId) ?? 0) + plan.qty);
      }
    }
    const subItems: OrderItem[] = [];
    for (const [productId, qty] of qtyByProduct) {
      const product = ctx.products.get(productId);
      // A discontinued product simply stops being delivered.
      if (product?.active) subItems.push(itemFor(productId, product, qty, 'sub'));
    }

    // 2. Add-ons were placed by addOnTomorrow and are kept as they are.
    const addonItems = existing?.items.filter((i) => i.source === 'addon') ?? [];

    // 3. Status: an order is delivered if anything is in it; otherwise we keep
    //    a skipped/paused row so the calendar can show it.
    let status: 'scheduled' | 'skipped' | 'paused';
    if (subItems.length + addonItems.length > 0) status = 'scheduled';
    else if (planStatuses.includes('paused')) status = 'paused';
    else if (planStatuses.includes('skipped')) status = 'skipped';
    else {
      // Nothing for this date any more (e.g. subscription cancelled before cutoff).
      if (!existing) return 'none';
      await releaseRewardIfAttached(tx, uid, reward?.orderId, orderId);
      await tx`delete from orders where id = ${orderId}`;
      return 'deleted';
    }

    // 4. Free-curd reward (30-day streak) rides on the next order that is
    //    actually delivered. If this order stops being delivered, give it back.
    let rewardItems = existing?.items.filter((i) => i.source === 'reward') ?? [];
    if (status === 'scheduled' && rewardItems.length === 0 && reward && !reward.orderId) {
      const curd = ctx.products.get(REWARD_PRODUCT_ID);
      if (curd) {
        rewardItems = [itemFor(REWARD_PRODUCT_ID, curd, 1, 'reward')];
        await tx`update rewards set order_id = ${orderId} where id = ${`${uid}_30`}`;
      }
    } else if (status !== 'scheduled' && rewardItems.length > 0) {
      await releaseRewardIfAttached(tx, uid, reward?.orderId, orderId);
      rewardItems = [];
    }

    const items = [...subItems, ...addonItems, ...rewardItems];
    const route = user.routeId ? ctx.routes.get(user.routeId) : undefined;
    const next = {
      customerName: user.name as string,
      address: user.address ?? null,
      instructions: (user.instructions as string) ?? '',
      routeId: (user.routeId as string | null) ?? null,
      riderId: route?.riderId ?? null,
      stopSeq: (user.stopSeq as number | null) ?? null,
      items,
      totalPaise: orderTotal(items),
      status,
    };

    // Skip the write when nothing changed, so tick doesn't touch every order
    // every 5 minutes (cost, and live listeners in the apps would re-fire).
    if (existing && sameOrder(existing, next)) return 'unchanged';
    await tx`
      insert into orders (id, date, uid, customer_name, address, instructions, route_id, rider_id, stop_seq,
                          items, total_paise, status, reason, proof, review, locked, updated_at)
      values (${orderId}, ${date}, ${uid}, ${next.customerName}, ${next.address === null ? null : json(tx, next.address)},
              ${next.instructions}, ${next.routeId}, ${next.riderId}, ${next.stopSeq},
              ${json(tx, next.items)}, ${next.totalPaise}, ${next.status}, null, null, null, false, now())
      on conflict (id) do update set
        customer_name = excluded.customer_name, address = excluded.address, instructions = excluded.instructions,
        route_id = excluded.route_id, rider_id = excluded.rider_id, stop_seq = excluded.stop_seq,
        items = excluded.items, total_paise = excluded.total_paise, status = excluded.status,
        reason = null, proof = null, review = null, locked = false, updated_at = now()`;
    return existing ? 'updated' : 'created';
  }) as Promise<MaterializeResult>;
}

/** Rebuilds today and tomorrow for one customer after they change something. */
export async function refreshUpcomingOrders(q: Sql, uid: string, today: IsoDate, tomorrow: IsoDate, ctx: MaterializeContext): Promise<void> {
  await materializeOrder(q, uid, today, ctx);
  await materializeOrder(q, uid, tomorrow, ctx);
}

async function releaseRewardIfAttached(tx: Tx, uid: string, attachedTo: string | null | undefined, orderId: string): Promise<void> {
  if (attachedTo === orderId) await tx`update rewards set order_id = null where id = ${`${uid}_30`}`;
}

function sameOrder(a: OrderDoc, b: Pick<OrderDoc, 'customerName' | 'address' | 'instructions' | 'routeId' | 'riderId' | 'stopSeq' | 'items' | 'totalPaise' | 'status'>): boolean {
  const pick = (o: typeof b) => stable([o.customerName, o.address, o.instructions, o.routeId, o.riderId, o.stopSeq, o.items, o.totalPaise, o.status]);
  return pick(a) === pick(b);
}

/**
 * JSON text with object keys sorted. Postgres jsonb stores keys in its own
 * order, so a plain JSON.stringify of what we read back would never equal
 * what we built, and every order would look "changed" on every tick.
 */
function stable(value: unknown): string {
  return JSON.stringify(value, (_key, v) =>
    v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.entries(v).sort(([x], [y]) => x.localeCompare(y))) : v,
  );
}
