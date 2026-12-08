/**
 * One Postgres connection pool for the whole function instance.
 *
 * We talk to the database directly (not through the REST API) because the
 * wallet needs real multi-statement transactions: `sql.begin(async (tx) => ...)`
 * commits all of it or none of it.
 *
 * `transform` converts snake_case columns to camelCase on the way out and back,
 * so rows look like the TypeScript types (`totalPaise`, `routeId`). JSON columns
 * (items, proof, ...) are stored in camelCase already and are left alone.
 */
import postgres from 'postgres';
import { env } from '../env.ts';

export type Sql = postgres.Sql;
export type Tx = postgres.TransactionSql;
/** Either the pool or a transaction: both can run queries. */
export type Q = Sql | Tx;

let pool: Sql | null = null;

export function sql(): Sql {
  pool ??= connect(env('SUPABASE_DB_URL'));
  return pool;
}

/** Tests point this at an in-memory Postgres. */
export function useSql(custom: Sql | null): void {
  pool = custom;
}

export function connect(url: string, max = 3): Sql {
  return postgres(url, {
    max,
    prepare: false, // works through Supabase's connection pooler too
    onnotice: () => {}, // Postgres NOTICE messages are noise here
    transform: { column: { to: postgres.fromCamel, from: postgres.toCamel } },
  });
}

/** Wraps a value for a jsonb column. */
export function json(q: Q, value: unknown) {
  return q.json(value as postgres.JSONValue);
}
