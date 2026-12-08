/**
 * Edge Function `api`: every app request is `POST /functions/v1/api/<name>`.
 *
 * 1. Check the caller's JWT with Supabase Auth (a forged or expired token fails here).
 * 2. Build the caller context (uid, role from app_metadata, email).
 * 3. Run the handler. Errors become `{ error: { code, message } }` with an HTTP status.
 */
import { ApiError } from '../_shared/errors.ts';
import { handlers } from '../_shared/api/index.ts';
import { Ctx } from '../_shared/services/auth.ts';
import { adminClient } from '../_shared/services/authAdmin.ts';
import { Role } from '../_shared/types.ts';

// The admin panel runs in a browser on another origin, so it needs CORS headers.
const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function reply(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });
}

async function authenticate(req: Request): Promise<Ctx> {
  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer /i, '');
  if (!token) throw new ApiError('unauthenticated', 'Please sign in again.');
  const { data, error } = await adminClient().auth.getUser(token);
  if (error || !data.user) throw new ApiError('unauthenticated', 'Please sign in again.');
  return {
    uid: data.user.id,
    role: (data.user.app_metadata?.role as Role | undefined) ?? null,
    email: data.user.email ?? null,
  };
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    if (req.method !== 'POST') throw new ApiError('invalid-argument', 'Use POST.');
    const name = new URL(req.url).pathname.split('/').filter(Boolean).pop() ?? '';
    const handler = Object.hasOwn(handlers, name) ? handlers[name] : undefined;
    if (!handler) throw new ApiError('not-found', `Unknown function ${name}.`);
    const ctx = await authenticate(req);
    const body = await req.json().catch(() => ({}));
    return reply(await handler(ctx, body));
  } catch (err) {
    if (err instanceof ApiError) return reply({ error: { code: err.code, message: err.message } }, err.status);
    console.error('unhandled', err);
    return reply({ error: { code: 'internal', message: 'Something went wrong. Please try again.' } }, 500);
  }
});
