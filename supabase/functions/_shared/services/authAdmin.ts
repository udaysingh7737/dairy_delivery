/**
 * Service-role access to Supabase Auth: the only place roles are written.
 * Phone accounts are Auth users with an email derived from the number (phoneAccount.ts).
 */
import { createClient } from '@supabase/supabase-js';
import { env } from '../env.ts';
import { Role } from '../types.ts';
import { phoneEmail } from './phoneAccount.ts';

export function adminClient() {
  return createClient(env('SUPABASE_URL'), env('SUPABASE_SERVICE_ROLE_KEY'), { auth: { persistSession: false, autoRefreshToken: false } });
}

export async function setRole(uid: string, role: Role): Promise<void> {
  const { error } = await adminClient().auth.admin.updateUserById(uid, { app_metadata: { role } });
  if (error) throw new Error(`setRole failed: ${error.message}`);
}

/** Edits an existing Auth user's derived email (so a new phone logs into the same
 * account) and/or display name. Pass only what changed. */
export async function updatePhoneUser(uid: string, opts: { phone?: string; name?: string }): Promise<void> {
  const attrs: Record<string, unknown> = {};
  if (opts.phone) attrs.email = phoneEmail(opts.phone);
  if (opts.name) attrs.user_metadata = { name: opts.name };
  if (Object.keys(attrs).length === 0) return;
  const { error } = await adminClient().auth.admin.updateUserById(uid, attrs);
  if (error) throw new Error(`updateUser failed: ${error.message}`);
}

export async function createPhoneUser(phone: string, name: string, role: Role): Promise<string> {
  const { data, error } = await adminClient().auth.admin.createUser({
    email: phoneEmail(phone),
    email_confirm: true,
    user_metadata: { name },
    app_metadata: { role },
  });
  if (error || !data.user) throw new Error(`createUser failed: ${error?.message}`);
  return data.user.id;
}
