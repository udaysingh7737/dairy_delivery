/**
 * Row-level security, run as the real `authenticated` role with a fake JWT.
 * Clients read only what they own; the only client write is a user's own
 * name / address / instructions.
 */
import { PGlite } from '@electric-sql/pglite';
import { addDays, istDate } from '../../../supabase/functions/_shared/domain/time.ts';
import { ids, newPglite } from '../helpers/testdb.ts';

let pg: PGlite;
const today = istDate(Date.now());
const tomorrow = addDays(today, 1);

beforeAll(async () => {
  pg = await newPglite();
  // Seed as the superuser (bypasses RLS), like the Edge Functions do with the service-role key.
  const user = (id: string, role: string, name: string) =>
    `insert into auth.users (id, raw_app_meta_data) values ('${id}', '{"role":"${role}"}');
     insert into users (id, role, name) values ('${id}', '${role}', '${name}');`;
  await pg.exec(`
    ${user(ids.alice, 'customer', 'Alice')} ${user(ids.bob, 'customer', 'Bob')}
    ${user(ids.riderA, 'rider', 'Rider A')} ${user(ids.riderB, 'rider', 'Rider B')} ${user(ids.admin, 'admin', 'Admin')}
    insert into wallets (uid, balance_paise) values ('${ids.alice}', 140000);
    insert into wallet_txns (id, uid, type, kind, amount_paise, balance_after) values ('t1', '${ids.alice}', 'debit', 'delivery', 6000, 134000);
    insert into products (id, name, unit, price_paise) values ('milk', 'Milk', '1 L', 3000);
    insert into demand (date) values ('${tomorrow}');
    insert into orders (id, date, uid, rider_id, status) values
      ('${today}_alice', '${today}', '${ids.alice}', '${ids.riderA}', 'scheduled'),
      ('${tomorrow}_alice', '${tomorrow}', '${ids.alice}', '${ids.riderA}', 'scheduled'),
      ('${today}_bob', '${today}', '${ids.bob}', '${ids.riderB}', 'scheduled');
  `);
});
afterAll(async () => pg.close());

/** Runs one statement as a signed-in user and returns the rows (or the error message). */
async function as(uid: string | null, role: string | null, statement: string): Promise<{ rows: Record<string, unknown>[]; error?: string }> {
  const claims = uid ? JSON.stringify({ sub: uid, role: 'authenticated', app_metadata: role ? { role } : {} }) : '';
  await pg.exec(`set role ${uid ? 'authenticated' : 'anon'}; select set_config('request.jwt.claims', '${claims}', false);`);
  try {
    const res = await pg.query(statement);
    return { rows: res.rows as Record<string, unknown>[] };
  } catch (e) {
    return { rows: [], error: String((e as Error).message) };
  } finally {
    await pg.exec('reset role');
  }
}
const customer = (uid: string, sql: string) => as(uid, 'customer', sql);
const rider = (uid: string, sql: string) => as(uid, 'rider', sql);
const admin = (sql: string) => as(ids.admin, 'admin', sql);

describe('customers', () => {
  test('read own user, wallet, orders and txns', async () => {
    expect((await customer(ids.alice, `select id from users where id = '${ids.alice}'`)).rows).toHaveLength(1);
    expect((await customer(ids.alice, 'select * from wallets')).rows).toHaveLength(1);
    expect((await customer(ids.alice, 'select * from orders')).rows).toHaveLength(2);
    expect((await customer(ids.alice, 'select * from wallet_txns')).rows).toHaveLength(1);
  });

  test("cannot read someone else's data (rows are simply invisible)", async () => {
    expect((await customer(ids.alice, `select * from users where id = '${ids.bob}'`)).rows).toHaveLength(0);
    expect((await customer(ids.alice, `select * from orders where uid = '${ids.bob}'`)).rows).toHaveLength(0);
    expect((await customer(ids.bob, 'select * from wallet_txns')).rows).toHaveLength(0);
    expect((await customer(ids.alice, 'select * from demand')).rows).toHaveLength(0);
  });

  test('can update own name, address and instructions', async () => {
    const r = await customer(ids.alice, `update users set name = 'Alice K', instructions = 'Ring bell', address = '{"text":"12 MG Road"}' where id = '${ids.alice}' returning name`);
    expect(r.error).toBeUndefined();
    expect(r.rows).toEqual([{ name: 'Alice K' }]);
  });

  test('cannot change role, route, stop or phone (column grant)', async () => {
    expect((await customer(ids.alice, `update users set role = 'admin' where id = '${ids.alice}'`)).error).toMatch(/permission denied/);
    expect((await customer(ids.alice, `update users set route_id = 'routeB' where id = '${ids.alice}'`)).error).toMatch(/permission denied/);
    expect((await customer(ids.alice, `update users set phone = '+910000000000' where id = '${ids.alice}'`)).error).toMatch(/permission denied/);
  });

  test("cannot update someone else's profile or insert a user", async () => {
    expect((await customer(ids.alice, `update users set name = 'Hacked' where id = '${ids.bob}' returning id`)).rows).toHaveLength(0);
    expect((await customer(ids.alice, `insert into users (id, role) values (gen_random_uuid(), 'admin')`)).error).toMatch(/permission denied/);
  });

  test('cannot write business data', async () => {
    expect((await customer(ids.alice, `update wallets set balance_paise = 99999999`)).error).toMatch(/permission denied/);
    expect((await customer(ids.alice, `update orders set status = 'skipped'`)).error).toMatch(/permission denied/);
    expect((await customer(ids.alice, `insert into wallet_txns (id, uid, type, kind, amount_paise, balance_after) values ('x', '${ids.alice}', 'credit', 'manual', 1, 1)`)).error).toMatch(/permission denied/);
    expect((await customer(ids.alice, `update products set price_paise = 1`)).error).toMatch(/permission denied/);
    expect((await customer(ids.alice, `delete from orders`)).error).toMatch(/permission denied/);
  });

  test('anyone signed in can read the catalogue; signed-out cannot', async () => {
    expect((await customer(ids.bob, 'select * from products')).rows).toHaveLength(1);
    expect((await as(null, null, 'select * from products')).error).toMatch(/permission denied/);
  });
});

describe('riders', () => {
  test("see today's orders on their route only", async () => {
    const r = await rider(ids.riderA, 'select id from orders');
    expect(r.rows).toEqual([{ id: `${today}_alice` }]); // not tomorrow's, not rider B's
  });

  test('cannot mark an order delivered directly', async () => {
    expect((await rider(ids.riderA, `update orders set status = 'delivered'`)).error).toMatch(/permission denied/);
  });

  test("cannot read customers' profiles or wallets", async () => {
    expect((await rider(ids.riderA, `select * from users where id = '${ids.alice}'`)).rows).toHaveLength(0);
    expect((await rider(ids.riderA, 'select * from wallets')).rows).toHaveLength(0);
  });
});

describe('admin', () => {
  test('reads everything, still writes nothing directly', async () => {
    expect((await admin(`select * from users where id = '${ids.bob}'`)).rows).toHaveLength(1);
    expect((await admin('select * from orders')).rows).toHaveLength(3);
    expect((await admin('select * from demand')).rows).toHaveLength(1);
    expect((await admin(`update wallets set balance_paise = 1`)).error).toMatch(/permission denied/);
  });
});
