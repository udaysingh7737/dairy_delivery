/**
 * Edge Function `phone-login`: POST { phone, otp, app: 'customer' | 'rider' } → { tokenHash }.
 * Public (no JWT): the OTP is the check. See _shared/services/phoneLogin.ts for the demo caveat.
 */
import { ApiError } from '../_shared/errors.ts';
import { DEFAULT_OTP, phoneLogin } from '../_shared/services/phoneLogin.ts';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    if (req.method !== 'POST') throw new ApiError('invalid-argument', 'Use POST.');
    const body = await req.json().catch(() => ({}));
    return reply(await phoneLogin(body, Deno.env.get('DEMO_OTP') || DEFAULT_OTP));
  } catch (err) {
    if (err instanceof ApiError) return reply({ error: { code: err.code, message: err.message } }, err.status);
    console.error('phone-login failed', err);
    return reply({ error: { code: 'internal', message: 'Something went wrong. Please try again.' } }, 500);
  }
});
