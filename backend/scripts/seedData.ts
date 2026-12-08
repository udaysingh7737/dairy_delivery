/**
 * Demo data, dates relative to TODAY in IST.
 *
 * Safe to re-run: before writing, everything that belongs to the seeded users
 * is deleted, so a re-run resets the world to a known state (including
 * anything you changed while testing).
 *
 *   6 products · 2 routes · 2 riders · 20 customers · admin
 *   subscriptions · 7 days of history (mixed statuses) with matching wallet_txns
 *   today's + tomorrow's orders (built by the real materializer) · 2 offers · settings
 *
 * Active customer +91 90000 00001: 12-day streak, ₹1,400 balance.
 *
 * Auth users are created by `ensureUser` (the CLI uses the Supabase Admin API,
 * the tests a stub), so this file only deals with the database.
 */
import { formatRupees, IntroPricing, OrderItem, priceOrder } from '../../supabase/functions/_shared/domain/pricing.ts';
import { subscriptionDay, SubscriptionData } from '../../supabase/functions/_shared/domain/schedule.ts';
import { applyDay, emptyStreak, outcomeFor, StreakData } from '../../supabase/functions/_shared/domain/streak.ts';
import { addDays, istDate, istDateTimeToMs } from '../../supabase/functions/_shared/domain/time.ts';
import { json, Sql, useSql } from '../../supabase/functions/_shared/services/db.ts';
import { loadContext, materializeOrder } from '../../supabase/functions/_shared/services/materialize.ts';
import { DEFAULT_SETTINGS } from '../../supabase/functions/_shared/services/settings.ts';
import { OrderDoc, ProductDoc, Role } from '../../supabase/functions/_shared/types.ts';

// ---------------------------------------------------------------- reference data

export const PRODUCTS: Record<string, ProductDoc> = {
  toned_milk: { name: 'Toned Milk', unit: '500 ml', pricePaise: 3000, active: true, returnableBottle: true, sortOrder: 1 },
  full_cream: { name: 'Full Cream Milk', unit: '500 ml', pricePaise: 3600, active: true, returnableBottle: true, sortOrder: 2 },
  cow_milk: { name: 'A2 Cow Milk', unit: '1 L', pricePaise: 8000, active: true, returnableBottle: true, sortOrder: 3 },
  curd: { name: 'Curd', unit: '400 g', pricePaise: 4500, active: true, returnableBottle: false, sortOrder: 4 },
  paneer: { name: 'Paneer', unit: '200 g', pricePaise: 9000, active: true, returnableBottle: false, sortOrder: 5 },
  ghee: { name: 'Desi Ghee', unit: '500 ml', pricePaise: 42000, active: true, returnableBottle: false, sortOrder: 6 },
};

export const RIDERS = [
  { label: 'rider_a', phone: '+919000000011', name: 'Ramesh Kumar', routeId: 'route_a', routeName: 'Route A — Sector 21' },
  { label: 'rider_b', phone: '+919000000012', name: 'Suresh Yadav', routeId: 'route_b', routeName: 'Route B — Old Town' },
];

export const ADMIN = { label: 'admin_1', email: 'admin@dairy.test', password: 'Admin@123', name: 'Dairy Admin' };

const NAMES = [
  'Anita Desai', 'Vikram Singh', 'Meera Iyer', 'Arjun Mehta', 'Kavita Rao', 'Sanjay Gupta', 'Pooja Nair', 'Rohit Malhotra',
  'Sunita Joshi', 'Amit Patel', 'Neha Kapoor', 'Deepak Chauhan', 'Ritu Bansal', 'Manoj Tiwari', 'Shalini Saxena',
  'Karan Arora', 'Lakshmi Menon', 'Farhan Qureshi',
];

const INSTRUCTIONS = ['Ring bell', 'Leave at door', 'Hang bag on gate', 'Call on arrival', ''];

/** Creates (or finds) the Auth user, sets its role, and returns its real UUID. */
export type EnsureUser = (user: { label: string; role: Role; name: string; phone?: string; email?: string; password?: string }) => Promise<string>;
// Customers and riders have no password: they sign in by phone (email = phoneEmail(phone), see phoneAccount.ts).

// ---------------------------------------------------------------- helpers

/** Small deterministic PRNG so every run gives the same "random" history. */
function rng(seed: number): () => number {
  let a = seed;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const ts = (date: string, hhmm: string) => new Date(istDateTimeToMs(date, hhmm));

interface SeedCustomer {
  label: string;
  phone: string;
  name: string;
  routeId: string;
  stopSeq: number;
  address: { text: string; lat: number; lng: number };
  instructions: string;
  subs: Array<Omit<SubscriptionData, 'uid'> & { id: string }>;
  finalBalancePaise: number;
  /** Fixed outcomes for history days (offset from today, e.g. -3), overriding the random pick. */
  forced?: Record<number, { status: OrderDoc['status']; reason?: OrderDoc['reason'] }>;
  allDelivered?: boolean;
  streakOverride?: StreakData;
  introOfferId?: string;
  /** Returnable bottles currently with this customer (demo of bottle tracking). */
  bottlesOut?: number;
}

function sub(id: string, productId: string, qty: number, freq: SubscriptionData['freq'], startDate: string, extra: Partial<SubscriptionData> = {}) {
  return { id, productId, qty, freq, startDate, pauses: [], skips: [], qtyChanges: [], status: 'active' as const, endDate: null, introOfferId: null, ...extra };
}

// ---------------------------------------------------------------- main

export async function seedAll(sql: Sql, ensureUser: EnsureUser, log: (line: string) => void = console.log): Promise<void> {
  const today = istDate(Date.now());
  const day = (offset: number) => addDays(today, offset);
  log(`Seeding for IST date ${today}…`);

  // ---- customers
  const customers: SeedCustomer[] = [
    {
      label: 'cust_active',
      phone: '+919000000001',
      name: 'Priya Sharma',
      routeId: 'route_a',
      stopSeq: 1,
      address: { text: 'B-12, Sector 21, Noida', lat: 28.5921, lng: 77.3401 },
      instructions: 'Ring bell',
      subs: [sub('sub_active_milk', 'toned_milk', 2, { type: 'daily', days: [] }, day(-40))],
      finalBalancePaise: 140000, // ₹1,400
      allDelivered: true,
      // 12-day streak: the 7 seeded days plus 5 before history starts.
      streakOverride: { current: 12, best: 12, lastDate: day(-1), badges: ['streak_7'] },
      bottlesOut: 2,
    },
    {
      // Registered, no subscription yet: eligible for the intro offer.
      label: 'cust_new',
      phone: '+919000000002',
      name: 'Rahul Verma',
      routeId: 'route_b',
      stopSeq: 10,
      address: { text: 'H.No 45, Old Town Main Road', lat: 28.6562, lng: 77.2301 },
      instructions: 'Leave at door',
      subs: [],
      finalBalancePaise: 0,
    },
  ];

  let stopA = 2;
  let stopB = 1;
  NAMES.forEach((name, idx) => {
    const n = idx + 3; // cust_03 .. cust_20
    const label = `cust_${String(n).padStart(2, '0')}`;
    const routeId = n % 2 === 1 ? 'route_a' : 'route_b';
    const r = rng(n * 7919);
    const start = day(-30);
    const patterns = [
      [sub(`sub_${label}_1`, 'toned_milk', 1, { type: 'daily', days: [] }, start)],
      [sub(`sub_${label}_1`, 'full_cream', 1, { type: 'alternate', days: [] }, start)],
      [sub(`sub_${label}_1`, 'toned_milk', 2, { type: 'daily', days: [] }, start), sub(`sub_${label}_2`, 'curd', 1, { type: 'weekdays', days: [6, 7] }, start)],
      [sub(`sub_${label}_1`, 'cow_milk', 1, { type: 'weekdays', days: [1, 3, 5] }, start)],
      [sub(`sub_${label}_1`, 'full_cream', 2, { type: 'daily', days: [] }, start, { pauses: [{ from: day(-4), to: day(-3) }] })],
      [sub(`sub_${label}_1`, 'toned_milk', 1, { type: 'daily', days: [] }, start, { skips: [day(-2)] })],
    ];
    const c: SeedCustomer = {
      label,
      phone: `+9198100000${String(n).padStart(2, '0')}`,
      name,
      routeId,
      stopSeq: routeId === 'route_a' ? stopA++ : stopB++,
      address: {
        text: `${100 + n}, ${routeId === 'route_a' ? 'Sector 21, Noida' : 'Old Town, Delhi'}`,
        lat: (routeId === 'route_a' ? 28.59 : 28.65) + r() * 0.01,
        lng: (routeId === 'route_a' ? 77.34 : 77.23) + r() * 0.01,
      },
      instructions: INSTRUCTIONS[n % INSTRUCTIONS.length],
      subs: patterns[n % patterns.length],
      finalBalancePaise: Math.round((30000 + r() * 220000) / 100) * 100,
    };
    if (label === 'cust_09') {
      // Ran out of money mid-week: skipped once, now low again (tomorrow will skip at cutoff).
      c.forced = { [-3]: { status: 'skipped_low_balance' } };
      c.finalBalancePaise = 4000;
    }
    if (label === 'cust_20') {
      // Joined 5 days ago on the intro offer (₹1/unit for the first 7 delivered days).
      c.subs = [sub(`sub_${label}_1`, 'toned_milk', 1, { type: 'daily', days: [] }, day(-5), { introOfferId: 'intro_7days' })];
      c.introOfferId = 'intro_7days';
      c.allDelivered = true;
    }
    customers.push(c);
  });

  // ---- auth users + roles first: we need their real UUIDs
  const uidOf = new Map<string, string>();
  uidOf.set(ADMIN.label, await ensureUser({ label: ADMIN.label, role: 'admin', name: ADMIN.name, email: ADMIN.email, password: ADMIN.password }));
  for (const r of RIDERS) uidOf.set(r.label, await ensureUser({ label: r.label, role: 'rider', name: r.name, phone: r.phone }));
  for (const c of customers) uidOf.set(c.label, await ensureUser({ label: c.label, role: 'customer', name: c.name, phone: c.phone }));
  const uid = (label: string) => uidOf.get(label)!;

  // ---- reset: delete everything that belongs to seeded users
  await resetSeededData(sql, [...uidOf.values()]);

  // ---- reference data
  await sql`
    insert into settings (id, cutoff, lockout, window_start, low_balance_days)
    values ('ops', ${DEFAULT_SETTINGS.cutoff}, ${DEFAULT_SETTINGS.lockout}, ${DEFAULT_SETTINGS.windowStart}, ${DEFAULT_SETTINGS.lowBalanceDays})
    on conflict (id) do update set cutoff = excluded.cutoff, lockout = excluded.lockout,
      window_start = excluded.window_start, low_balance_days = excluded.low_balance_days`;
  for (const [id, p] of Object.entries(PRODUCTS)) {
    await sql`
      insert into products (id, name, unit, price_paise, active, returnable_bottle, sort_order)
      values (${id}, ${p.name}, ${p.unit}, ${p.pricePaise}, ${p.active}, ${p.returnableBottle}, ${p.sortOrder})
      on conflict (id) do update set name = excluded.name, unit = excluded.unit, price_paise = excluded.price_paise,
        active = excluded.active, returnable_bottle = excluded.returnable_bottle, sort_order = excluded.sort_order`;
  }
  const offers = [
    ['recharge_2000', 'recharge_bonus', 'Recharge ₹2,000, get ₹100 extra', { minRechargePaise: 200000, bonusPaise: 10000 }, false],
    ['intro_7days', 'intro_price', 'Milk at ₹1 for your first 7 days', { days: 7, unitPricePaise: 100 }, true],
  ] as const;
  for (const [id, type, title, params, newOnly] of offers) {
    await sql`
      insert into offers (id, type, title, params, new_customers_only, start_date, end_date, per_customer_limit, active)
      values (${id}, ${type}, ${title}, ${json(sql, params)}, ${newOnly}, ${day(-30)}, ${day(90)}, 1, true)
      on conflict (id) do update set type = excluded.type, title = excluded.title, params = excluded.params,
        new_customers_only = excluded.new_customers_only, start_date = excluded.start_date, end_date = excluded.end_date,
        per_customer_limit = excluded.per_customer_limit, active = excluded.active`;
  }
  await sql`insert into users (id, role, name, phone, instructions) values (${uid(ADMIN.label)}, 'admin', ${ADMIN.name}, '', '')`;
  for (const r of RIDERS) {
    await sql`insert into users (id, role, name, phone, instructions, route_id) values (${uid(r.label)}, 'rider', ${r.name}, ${r.phone}, '', ${r.routeId})`;
    await sql`insert into routes (id, name, rider_id, hub) values (${r.routeId}, ${r.routeName}, ${uid(r.label)}, 'Noida Hub')`;
  }
  const riderOf = (routeId: string) => uid(RIDERS.find((r) => r.routeId === routeId)!.label);

  // ---- customers, subscriptions, 7 days of history with matching money
  const summary: string[] = [];
  for (const c of customers) {
    const cuid = uid(c.label);
    const deviceId = `seed-device-${c.label}`;
    await sql`
      insert into users (id, role, name, phone, address, instructions, route_id, stop_seq, device_id, bottles_out, created_at)
      values (${cuid}, 'customer', ${c.name}, ${c.phone}, ${json(sql, c.address)}, ${c.instructions}, ${c.routeId}, ${c.stopSeq}, ${deviceId}, ${c.bottlesOut ?? 0}, ${ts(day(-41), '10:00')})`;
    for (const s of c.subs) {
      await sql`
        insert into subscriptions (id, uid, product_id, qty, freq, start_date, pauses, skips, qty_changes, status, intro_offer_id, created_at)
        values (${s.id}, ${cuid}, ${s.productId}, ${s.qty}, ${json(sql, s.freq)}, ${s.startDate}, ${json(sql, s.pauses)}, ${json(sql, s.skips)},
                ${json(sql, s.qtyChanges)}, 'active', ${s.introOfferId ?? null}, ${ts(s.startDate, '09:00')})`;
    }

    // Replay the last 7 days: build each order, decide an outcome, charge delivered ones.
    const r = rng(c.label.length * 104729 + c.phone.charCodeAt(c.phone.length - 1));
    const history: Array<{ order: OrderDoc & { id: string }; chargePaise: number }> = [];
    let streak = emptyStreak();
    let introDays = 0;

    for (let offset = -7; offset <= -1; offset++) {
      const date = day(offset);
      const plans = c.subs.map((s) => ({ s, plan: subscriptionDay({ ...s, uid: cuid }, date) })).filter((p) => p.plan);
      if (plans.length === 0) {
        streak = applyDay(streak, date, outcomeFor(null)).streak;
        continue;
      }
      const items: OrderItem[] = plans
        .filter((p) => p.plan!.status === 'scheduled')
        .map((p) => ({
          productId: p.s.productId,
          name: PRODUCTS[p.s.productId].name,
          unit: PRODUCTS[p.s.productId].unit,
          qty: p.plan!.qty,
          unitPaise: PRODUCTS[p.s.productId].pricePaise,
          offerPaise: 0,
          source: 'sub' as const,
          returnable: PRODUCTS[p.s.productId].returnableBottle,
        }));

      let status: OrderDoc['status'];
      let reason: OrderDoc['reason'] = null;
      if (items.length === 0) status = plans.some((p) => p.plan!.status === 'paused') ? 'paused' : 'skipped';
      else if (c.forced?.[offset]) ({ status, reason = null } = c.forced[offset]);
      else if (c.allDelivered) status = 'delivered';
      else {
        const x = r();
        if (x < 0.82) status = 'delivered';
        else {
          status = 'not_delivered';
          reason = x < 0.88 ? 'customer_unavailable' : x < 0.92 ? 'gate_locked' : x < 0.95 ? 'address_not_found' : 'missed_delivery_window';
        }
      }

      let chargePaise = 0;
      let pricedItems = items;
      if (status === 'delivered') {
        const intro: IntroPricing | null = c.introOfferId
          ? { offerId: c.introOfferId, productId: c.subs[0].productId, unitPricePaise: 100, days: 7, deliveredDays: introDays }
          : null;
        const priced = priceOrder(items, intro);
        if (priced.introApplied) introDays++;
        pricedItems = priced.items;
        chargePaise = priced.totalPaise;
      }

      // Rider tap time: 05:07 for stop 1, a few minutes later per stop.
      const tapMs = istDateTimeToMs(date, `0${5 + Math.floor(c.stopSeq / 6)}:${String((c.stopSeq * 7) % 60).padStart(2, '0')}`);
      const order: OrderDoc & { id: string } = {
        id: `${date}_${cuid}`,
        date,
        uid: cuid,
        customerName: c.name,
        address: c.address,
        instructions: c.instructions,
        routeId: c.routeId,
        riderId: riderOf(c.routeId),
        stopSeq: c.stopSeq,
        items: pricedItems,
        totalPaise: pricedItems.reduce((sum, i) => sum + i.qty * i.unitPaise - i.offerPaise, 0),
        status,
        reason,
        proof:
          status === 'delivered' || status === 'not_delivered'
            ? { photoUrl: null, lat: c.address.lat, lng: c.address.lng, gpsTimeMs: tapMs, estTimeMs: tapMs }
            : null,
        locked: true,
      };
      history.push({ order, chargePaise });
      streak = applyDay(streak, date, outcomeFor({ status, reason })).streak;
    }

    // Money: an opening recharge sized so that after all charges the balance
    // equals finalBalancePaise. balance_after on every txn is the running total.
    const totalCharges = history.reduce((sum, h) => sum + h.chargePaise, 0);
    let balance = 0;
    if (c.subs.length > 0) {
      const opening = c.finalBalancePaise + totalCharges;
      const payId = `pay_seed_${c.label}`;
      balance = opening;
      await sql`
        insert into payment_orders (id, uid, amount_paise, offer_id, bonus_paise, status, payment_id, created_at)
        values (${`order_seed_${c.label}`}, ${cuid}, ${opening}, null, 0, 'paid', ${payId}, ${ts(day(-8), '19:00')})`;
      await sql`
        insert into wallet_txns (id, uid, type, kind, amount_paise, balance_after, ref, note, created_at)
        values (${`${payId}_credit`}, ${cuid}, 'credit', 'recharge', ${opening}, ${balance}, ${payId}, 'Wallet recharge', ${ts(day(-8), '19:00')})`;
    }
    for (const { order, chargePaise } of history) {
      await sql`
        insert into orders (id, date, uid, customer_name, address, instructions, route_id, rider_id, stop_seq, items, total_paise, status, reason, proof, locked, updated_at)
        values (${order.id}, ${order.date}, ${cuid}, ${order.customerName}, ${json(sql, order.address)}, ${order.instructions}, ${order.routeId}, ${order.riderId},
                ${order.stopSeq}, ${json(sql, order.items)}, ${order.totalPaise}, ${order.status}, ${order.reason},
                ${order.proof ? json(sql, order.proof) : null}, true, ${ts(order.date, '07:00')})`;
      if (chargePaise > 0) {
        balance -= chargePaise;
        const offer = order.items.reduce((s, i) => s + i.offerPaise, 0);
        const lines = order.items.map((i) => `${i.qty} × ${i.name} ${i.unit}`).join(', ');
        await sql`
          insert into wallet_txns (id, uid, type, kind, amount_paise, balance_after, ref, note, created_at)
          values (${`${order.id}_charge`}, ${cuid}, 'debit', 'delivery', ${chargePaise}, ${balance}, ${order.id},
                  ${`Delivery ${order.date}: ${lines}${offer > 0 ? ` · Intro offer saved ${formatRupees(offer)}` : ''}`}, ${ts(order.date, '06:45')})`;
      }
    }
    if (balance !== c.finalBalancePaise) throw new Error(`balance mismatch for ${c.label}: ${balance} vs ${c.finalBalancePaise}`);
    await sql`insert into wallets (uid, balance_paise) values (${cuid}, ${balance})`;

    // Streak (replayed from history, or the explicit one for the active customer) and rewards.
    const finalStreak = c.streakOverride ?? streak;
    await sql`
      insert into streaks (uid, current, best, last_date, badges)
      values (${cuid}, ${finalStreak.current}, ${finalStreak.best}, ${finalStreak.lastDate}, ${json(sql, finalStreak.badges)})`;
    if (finalStreak.badges.includes('streak_7')) {
      await sql`insert into rewards (id, uid, milestone, kind, created_at) values (${`${cuid}_7`}, ${cuid}, 7, 'badge', ${ts(day(-6), '07:05')})`;
    }
    if (c.introOfferId) {
      await sql`
        insert into offer_redemptions (id, offer_id, uid, count, total_discount_paise, address_key, device_id)
        values (${`${c.introOfferId}_${cuid}`}, ${c.introOfferId}, ${cuid}, ${introDays},
                ${history.reduce((s, h) => s + h.order.items.reduce((t, i) => t + i.offerPaise, 0), 0)},
                ${c.address.text.toLowerCase().replace(/[^a-z0-9]/g, '')}, ${deviceId})`;
    }
    const counts = history.reduce<Record<string, number>>((m, h) => ({ ...m, [h.order.status]: (m[h.order.status] ?? 0) + 1 }), {});
    summary.push(`${c.label.padEnd(12)} ${c.phone}  ${formatRupees(balance).padStart(10)}  streak ${String(finalStreak.current).padStart(2)}  ${JSON.stringify(counts)}`);
  }

  // ---- today + tomorrow: the real materializer, exactly as the tick job builds them
  useSql(sql);
  const ctx = await loadContext(sql, Date.now());
  for (const c of customers) {
    await materializeOrder(sql, uid(c.label), today, ctx);
    await materializeOrder(sql, uid(c.label), day(1), ctx);
  }

  log(summary.join('\n'));
  log(`\nDone. Today ${today}, tomorrow ${day(1)}.`);
  log(`Admin: ${ADMIN.email} / ${ADMIN.password}`);
}

/** Deletes every row owned by a seeded user, plus the seeded routes and demand, so re-runs start clean. */
async function resetSeededData(sql: Sql, uids: string[]) {
  const ids = sql(uids);
  await sql`delete from delivery_events where rider_id in ${ids}`;
  for (const table of ['orders', 'subscriptions', 'wallet_txns', 'payment_orders', 'offer_redemptions', 'rewards']) {
    await sql`delete from ${sql(table)} where uid in ${ids}`;
  }
  await sql`delete from wallets where uid in ${ids}`;
  await sql`delete from streaks where uid in ${ids}`;
  await sql`delete from routes where id in ${sql(RIDERS.map((r) => r.routeId))}`;
  await sql`delete from users where id in ${ids}`;
  await sql`delete from demand`;
  await sql`delete from audit_logs where actor_uid in ${ids}`;
}
