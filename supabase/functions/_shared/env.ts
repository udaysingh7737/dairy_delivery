/**
 * Reads a setting from the environment, in Edge Functions (Deno) and in tests (Node).
 * Secrets are set with `supabase secrets set` and never reach the Flutter apps.
 */
export function env(name: string, fallback?: string): string {
  // deno-lint-ignore no-explicit-any
  const g = globalThis as any;
  const value: string | undefined = g.Deno ? g.Deno.env.get(name) : g.process?.env?.[name];
  if (value !== undefined && value !== '') return value;
  if (fallback !== undefined) return fallback;
  throw new Error(`Missing environment variable ${name}`);
}
