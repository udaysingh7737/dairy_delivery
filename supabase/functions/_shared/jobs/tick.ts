/**
 * The scheduled job. pg_cron calls the `tick` Edge Function every 5 minutes;
 * each step checks the IST clock and is idempotent, so running it twice, late
 * or after a crash is safe.
 *
 *   1. always:        materialize today + tomorrow from subscriptions
 *   2. after cutoff:  lock tomorrow, skip orders the wallet can't cover, write demand
 *   3. after lockout: today's undelivered -> missed_delivery_window, then streaks
 *
 * (The old low-balance push step is gone: push is cut on the free plan and the
 * customer app shows the warning itself.)
 */
import { isAfterCutoff } from '../domain/cutoff.ts';
import { orderTotal } from '../domain/pricing.ts';
import { addDays, istDate, istMinutes, parseHHmm } from '../domain/time.ts';
import { json, Sql } from '../services/db.ts';
import { loadContext, materializeOrder, MaterializeContext } from '../services/materialize.ts';
import { OrderItem } from '../domain/pricing.ts';
import { updateStreaksForDate } from './streaks.ts';

export interface TickReport {
  today: string;
  materialized: number;
  lockedTomorrow: { locked: number; skippedLowBalance: number } | null;
  missed: number | null;
  streaksUpdated: number | null;
}

export async function runTick(q: Sql, nowMs = Date.now()): Promise<TickReport> {
  const ctx = await loadContext(q, nowMs);
  const today = istDate(nowMs);
  const tomorrow = addDays(today, 1);
  const minutes = istMinutes(nowMs);

  const report: TickReport = { today, materialized: 0, lockedTomorrow: null, missed: null, streaksUpdated: null };

  report.materialized = await materializeAll(q, today, tomorrow, ctx);
  if (isAfterCutoff(nowMs, ctx.settings.cutoff)) report.lockedTomorrow = await lockTomorrow(q, tomorrow);
  if (minutes >= parseHHmm(ctx.settings.lockout)) {
    report.missed = await markMissed(q, today);
    report.streaksUpdated = await updateStreaksForDate(q, today);
  }
  console.log('tick', JSON.stringify(report));
  return report;
}

/** Step 1. Every customer with an active subscription gets today/tomorrow rebuilt (frozen ones are skipped inside). */
async function materializeAll(q: Sql, today: string, tomorrow: string, ctx: MaterializeContext): Promise<number> {
  const rows = await q`select distinct uid from subscriptions where status = 'active'`;
  let changed = 0;
  for (const { uid } of rows) {
    for (const date of [today, tomorrow]) {
      const result = await materializeOrder(q, uid as string, date, ctx);
      if (result === 'created' || result === 'updated' || result === 'deleted') changed++;
    }
  }
  return changed;
}

/**
 * Step 2. After cutoff tomorrow is fixed: orders the wallet can't cover become
 * skipped_low_balance (never delivered, never charged), the rest are locked,
 * and demand('{tomorrow}') is written for the dairy. All in ONE transaction,
 * and demand.locked is the marker that this step is done.
 */
function lockTomorrow(q: Sql, tomorrow: string): Promise<{ locked: number; skippedLowBalance: number } | null> {
  return q.begin(async (tx) => {
    const [done] = await tx`select locked from demand where date = ${tomorrow} for update`;
    if (done?.locked === true) return null;

    const orders = await tx`
      select o.id, o.status, o.items, coalesce(w.balance_paise, 0) as balance
      from orders o left join wallets w on w.uid = o.uid
      where o.date = ${tomorrow} and o.locked = false`;

    const demand: Record<string, { name: string; qty: number }> = {};
    let skippedLowBalance = 0;
    for (const order of orders) {
      let status = order.status as string;
      if (status === 'scheduled') {
        const items = order.items as OrderItem[];
        if ((order.balance as number) < orderTotal(items)) {
          status = 'skipped_low_balance';
          skippedLowBalance++;
        } else {
          for (const item of items) {
            const current = demand[item.productId] ?? { name: item.name, qty: 0 };
            demand[item.productId] = { name: item.name, qty: current.qty + item.qty };
          }
        }
      }
      await tx`update orders set locked = true, status = ${status}, updated_at = now() where id = ${order.id}`;
    }
    await tx`
      insert into demand (date, items, locked, locked_at) values (${tomorrow}, ${json(tx, demand)}, true, now())
      on conflict (date) do update set items = excluded.items, locked = true, locked_at = now()`;
    return { locked: orders.length, skippedLowBalance };
  });
}

/** Step 3a. Still 'scheduled' after lockout = rider never marked it. No charge. */
async function markMissed(q: Sql, today: string): Promise<number> {
  const rows = await q`
    update orders set status = 'not_delivered', reason = 'missed_delivery_window', updated_at = now()
    where date = ${today} and status = 'scheduled' returning id`;
  return rows.length;
}
