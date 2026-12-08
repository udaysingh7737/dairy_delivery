/**
 * An in-memory Postgres (PGlite) with the real migration applied, so the SQL,
 * the transactions and the security policies are tested without Docker.
 *
 * Supabase provides the `auth` schema, the three API roles and the helper
 * functions auth.uid() / auth.jwt(); AUTH_STUB recreates just enough of them.
 */
import { PGlite } from '@electric-sql/pglite';
import { PGLiteSocketServer } from '@electric-sql/pglite-socket';
import { readdirSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { connect, Sql } from '../../../supabase/functions/_shared/services/db.ts';

const AUTH_STUB = `
  create role anon nologin;
  create role authenticated nologin;
  create role service_role nologin bypassrls;
  create schema auth;
  create table auth.users (
    id uuid primary key default gen_random_uuid(),
    phone text,
    email text,
    raw_app_meta_data jsonb not null default '{}',
    raw_user_meta_data jsonb not null default '{}'
  );
  -- Same behaviour as Supabase: the JWT claims of the current request are in a setting.
  create function auth.jwt() returns jsonb language sql stable as
    $$ select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb $$;
  create function auth.uid() returns uuid language sql stable as
    $$ select nullif(auth.jwt() ->> 'sub', '')::uuid $$;
  grant usage on schema public, auth to anon, authenticated, service_role;
  -- Supabase grants everything on new public tables to the API roles; the migration then revokes.
  alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
`;

const MIGRATIONS = resolve(__dirname, '../../../supabase/migrations');

export async function newPglite(): Promise<PGlite> {
  const pg = await PGlite.create();
  await pg.exec(AUTH_STUB);
  for (const file of readdirSync(MIGRATIONS).filter((f) => f.endsWith('.sql')).sort()) {
    await pg.exec(readFileSync(resolve(MIGRATIONS, file), 'utf8'));
  }
  return pg;
}

/** For the service tests: expose PGlite over a socket so the real `postgres` driver can use it. */
export async function startSqlServer(): Promise<{ sql: Sql; stop: () => Promise<void> }> {
  const pg = await newPglite();
  const server = new PGLiteSocketServer({ db: pg, port: 0, host: '127.0.0.1' });
  await server.start();
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  const address = (server as any).server.address() as { port: number };
  // One connection only: PGlite serves a single client at a time.
  const sql = connect(`postgres://postgres:postgres@127.0.0.1:${address.port}/postgres?sslmode=disable`, 1);
  return {
    sql,
    stop: async () => {
      await sql.end({ timeout: 1 });
      await server.stop();
      await pg.close();
    },
  };
}

/** Empties every table and puts the settings row back to its defaults. */
export async function resetData(sql: Sql): Promise<void> {
  await sql`truncate users, products, routes, subscriptions, orders, wallets, wallet_txns, payment_orders, offers,
            offer_redemptions, streaks, rewards, delivery_events, demand, audit_logs cascade`;
  await sql`delete from auth.users`;
  await sql`update settings set cutoff = '20:00', lockout = '07:00', window_start = '05:00', low_balance_days = 2`;
}

/** Test users have fixed UUIDs so the tests read well. */
export const ids = {
  alice: '00000000-0000-4000-8000-00000000a001',
  bob: '00000000-0000-4000-8000-00000000b002',
  riderA: '00000000-0000-4000-8000-0000000000a1',
  riderB: '00000000-0000-4000-8000-0000000000b1',
  admin: '00000000-0000-4000-8000-0000000000ad',
};

export async function addUser(sql: Sql, uid: string, role: 'customer' | 'rider' | 'admin', name: string, extra: { routeId?: string; stopSeq?: number } = {}) {
  await sql`insert into auth.users (id, raw_app_meta_data) values (${uid}, ${sql.json({ role })})`;
  await sql`insert into users (id, role, name, route_id, stop_seq) values (${uid}, ${role}, ${name}, ${extra.routeId ?? null}, ${extra.stopSeq ?? null})`;
}
