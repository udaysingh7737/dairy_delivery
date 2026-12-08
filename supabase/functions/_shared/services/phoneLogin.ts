/**
 * Demo phone login: number + OTP → a login token for the app.
 *
 * The OTP is the same for everybody ("123456", or the DEMO_OTP secret). There is no SMS, so
 * this is for a demo / assessment only: anybody who knows a phone number can sign in as it.
 * To go live, connect a real SMS provider in Supabase Auth and delete this function.
 *
 * The app then trades the returned `tokenHash` for a real session (supabase.auth.verifyOTP),
 * so every later request, RLS rule and role check works exactly as with a normal login.
 */
import { ApiError } from '../errors.ts';
import { adminClient } from './authAdmin.ts';
import { sql } from './db.ts';
import { normalizePhone, phoneEmail } from './phoneAccount.ts';

export type LoginApp = 'customer' | 'rider';

export const DEFAULT_OTP = '123456';

export async function phoneLogin(input: { phone: unknown; otp: unknown; app: unknown }, demoOtp: string): Promise<{ tokenHash: string }> {
  const phone = typeof input.phone === 'string' ? normalizePhone(input.phone) : null;
  if (!phone) throw new ApiError('invalid-argument', 'Enter your 10-digit mobile number.');
  if (input.otp !== demoOtp) throw new ApiError('permission-denied', 'That code is not right. Please try again.');
  const app: LoginApp = input.app === 'rider' ? 'rider' : 'customer';

  const email = phoneEmail(phone);
  const admin = adminClient();
  const [found] = await sql()`select id from auth.users where email = ${email}`;

  if (!found) {
    // Only the customer app may create accounts. Riders are added by the admin.
    if (app !== 'customer') throw new ApiError('not-found', 'No rider account for this number. Ask your admin.');
    const { error } = await admin.auth.admin.createUser({ email, email_confirm: true });
    if (error) throw new Error(`createUser failed: ${error.message}`);
  }

  // A one-time login link, never emailed: we only use its token.
  const { data, error } = await admin.auth.admin.generateLink({ type: 'magiclink', email });
  if (error || !data.properties?.hashed_token) throw new Error(`generateLink failed: ${error?.message}`);
  return { tokenHash: data.properties.hashed_token };
}
