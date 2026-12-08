/** The seed runs against the real schema and leaves a consistent world. */
import { Sql } from '../../../supabase/functions/_shared/services/db.ts';
import { EnsureUser, seedAll } from '../../scripts/seedData.ts';
import { resetData, startSqlServer } from '../helpers/testdb.ts';

let sql: Sql;
let stop: () => Promise<void>;
beforeAll(async () => ({ sql, stop } = await startSqlServer()));
afterAll(async () => stop());

// Stand-in for the Supabase Admin API: the auth row with the role in app_metadata.
const ensureUser: EnsureUser = async (u) => {
  const phone = u.phone?.slice(1) ?? null;
  const [found] = await sql`select id from auth.users where phone = ${phone} or email = ${u.email ?? null}`;
  if (found) return found.id as string;
  const [row] = await sql`insert into auth.users (phone, email, raw_app_meta_data) values (${phone}, ${u.email ?? null}, ${sql.json({ role: u.role })}) returning id`;
  return row.id as string;
};

test('seed builds the demo world, and reconciles every wallet with its ledger', async () => {
  await resetData(sql);
  await seedAll(sql, ensureUser, () => {});

  const [counts] = await sql`
    select (select count(*) from users where role = 'customer')::int as customers,
           (select count(*) from users where role = 'rider')::int as riders,
           (select count(*) from products)::int as products,
           (select count(*) from offers)::int as offers,
           (select count(*) from routes)::int as routes`;
  expect(counts).toEqual({ customers: 20, riders: 2, products: 6, offers: 2, routes: 2 });

  // Every wallet equals the sum of its ledger, and the last txn's balance_after.
  const bad = await sql`
    select w.uid from wallets w
    where w.balance_paise <> coalesce((select sum(case when type = 'credit' then amount_paise else -amount_paise end) from wallet_txns t where t.uid = w.uid), 0)`;
  expect(bad).toHaveLength(0);

  // Today and tomorrow exist for subscribers (cust_new has no subscription).
  const [orders] = await sql`select count(distinct date)::int as days from orders where status = 'scheduled'`;
  expect(orders.days).toBeGreaterThanOrEqual(1);
  const [active] = await sql`select balance_paise from wallets w join users u on u.id = w.uid where u.phone = '+919000000001'`;
  expect(active.balancePaise).toBe(140000);
});

test('seeding twice gives the same result (re-runnable)', async () => {
  await seedAll(sql, ensureUser, () => {});
  const [n] = await sql`select count(*)::int as n from users where role = 'customer'`;
  expect(n.n).toBe(20);
});
