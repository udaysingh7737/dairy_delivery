/**
 * The order materializer and the scheduled tick: subscriptions become orders,
 * a skip empties tomorrow, and after cutoff demand is locked and written.
 */
import { istDateTimeToMs } from '../../../supabase/functions/_shared/domain/time.ts';
import { runTick } from '../../../supabase/functions/_shared/jobs/tick.ts';
import { Sql } from '../../../supabase/functions/_shared/services/db.ts';
import { loadContext, materializeOrder } from '../../../supabase/functions/_shared/services/materialize.ts';
import { addUser, ids, resetData, startSqlServer } from '../helpers/testdb.ts';

const TODAY = '2026-12-08';
const TOMORROW = '2026-12-09';
let sql: Sql;
let stop: () => Promise<void>;
beforeAll(async () => ({ sql, stop } = await startSqlServer()));
afterAll(async () => stop());

beforeEach(async () => {
  await resetData(sql);
  await addUser(sql, ids.alice, 'customer', 'Alice', { routeId: 'routeA', stopSeq: 1 });
  await addUser(sql, ids.bob, 'customer', 'Bob', { routeId: 'routeA', stopSeq: 2 });
  await addUser(sql, ids.riderA, 'rider', 'Rider A');
  await sql`insert into routes (id, name, rider_id) values ('routeA', 'Route A', ${ids.riderA})`;
  await sql`insert into products (id, name, unit, price_paise) values ('milk', 'Toned Milk', '500 ml', 3000)`;
  for (const [uid, balance] of [[ids.alice, 100000], [ids.bob, 1000]] as const) {
    await sql`insert into wallets (uid, balance_paise) values (${uid}, ${balance})`;
    await sql`insert into subscriptions (uid, product_id, qty, freq, start_date)
              values (${uid}, 'milk', 2, ${sql.json({ type: 'daily', days: [] })}, '2026-12-01')`;
  }
});

test('tick builds today and tomorrow from subscriptions, once', async () => {
  const first = await runTick(sql, istDateTimeToMs(TODAY, '12:00'));
  expect(first.materialized).toBe(4);
  const second = await runTick(sql, istDateTimeToMs(TODAY, '12:05'));
  expect(second.materialized).toBe(0); // nothing changed, nothing written
  const rows = await sql`select id, route_id, rider_id, stop_seq, total_paise from orders where date = ${TOMORROW} order by stop_seq`;
  expect(rows).toEqual([
    { id: `${TOMORROW}_${ids.alice}`, routeId: 'routeA', riderId: ids.riderA, stopSeq: 1, totalPaise: 6000 },
    { id: `${TOMORROW}_${ids.bob}`, routeId: 'routeA', riderId: ids.riderA, stopSeq: 2, totalPaise: 6000 },
  ]);
});

test("a skip before cutoff turns tomorrow's order into 'skipped' and out of demand", async () => {
  const nowMs = istDateTimeToMs(TODAY, '19:00');
  await runTick(sql, nowMs);
  await sql`update subscriptions set skips = ${sql.json([TOMORROW])} where uid = ${ids.alice}`;
  const ctx = await loadContext(sql, nowMs);
  expect(await materializeOrder(sql, ids.alice, TOMORROW, ctx)).toBe('updated');
  const [o] = await sql`select status from orders where id = ${`${TOMORROW}_${ids.alice}`}`;
  expect(o.status).toBe('skipped');
});

test('after cutoff: tomorrow is locked, a low wallet is skipped, demand is written once', async () => {
  const report = await runTick(sql, istDateTimeToMs(TODAY, '20:05'));
  expect(report.lockedTomorrow).toEqual({ locked: 2, skippedLowBalance: 1 });
  const orders = await sql`select uid, status, locked from orders where date = ${TOMORROW} order by stop_seq`;
  expect(orders).toEqual([
    { uid: ids.alice, status: 'scheduled', locked: true },
    { uid: ids.bob, status: 'skipped_low_balance', locked: true }, // ₹10 < ₹60
  ]);
  const [demand] = await sql`select items, locked from demand where date = ${TOMORROW}`;
  expect(demand).toEqual({ items: { milk: { name: 'Toned Milk', qty: 2 } }, locked: true });

  expect((await runTick(sql, istDateTimeToMs(TODAY, '20:10'))).lockedTomorrow).toBeNull(); // already done
  // A locked day is frozen: changing the subscription afterwards changes nothing.
  const ctx = await loadContext(sql, istDateTimeToMs(TODAY, '20:15'));
  expect(await materializeOrder(sql, ids.alice, TOMORROW, ctx)).toBe('frozen');
});
