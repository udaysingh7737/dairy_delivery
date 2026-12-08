/**
 * npm run seed — fills the Supabase project named in backend/.env.local with demo data.
 *
 * backend/.env.local (gitignored) needs:
 *   SUPABASE_URL=https://<ref>.supabase.co
 *   SUPABASE_SERVICE_ROLE_KEY=...      (Project settings → API → service_role)
 *   SUPABASE_DB_URL=postgresql://postgres.<ref>:<password>@aws-0-<region>.pooler.supabase.com:5432/postgres
 *
 * It writes REAL data into that project and resets the seeded users to a known
 * state, so run it on purpose.
 */
import { createClient } from '@supabase/supabase-js';
import { existsSync } from 'node:fs';
import { connect } from '../../supabase/functions/_shared/services/db.ts';
import { phoneEmail } from '../../supabase/functions/_shared/services/phoneAccount.ts';
import { EnsureUser, seedAll } from './seedData.ts';

if (existsSync('.env.local')) process.loadEnvFile('.env.local');
const need = (name: string): string => {
  const v = process.env[name];
  if (!v) throw new Error(`Missing ${name} in backend/.env.local`);
  return v;
};

async function main() {
  const url = need('SUPABASE_URL');
  const sql = connect(need('SUPABASE_DB_URL'), 1);
  const admin = createClient(url, need('SUPABASE_SERVICE_ROLE_KEY'), { auth: { persistSession: false, autoRefreshToken: false } });
  console.log(`Seeding ${url}`);

  const ensureUser: EnsureUser = async (u) => {
    // Phone users get the email derived from their number (that is what phone-login looks up).
    // An older phone-only seed user is found by phone and given the email.
    const email = u.phone ? phoneEmail(u.phone) : u.email!;
    const [found] = await sql`select id from auth.users where email = ${email} ${u.phone ? sql`or phone = ${u.phone.slice(1)}` : sql``}`;
    const attrs = {
      app_metadata: { role: u.role },
      user_metadata: { name: u.name },
      email,
      email_confirm: true,
      ...(u.password ? { password: u.password } : {}),
    };
    if (found) {
      const { error } = await admin.auth.admin.updateUserById(found.id as string, attrs);
      if (error) throw new Error(`update ${u.label}: ${error.message}`);
      return found.id as string;
    }
    const { data, error } = await admin.auth.admin.createUser(attrs);
    if (error || !data.user) throw new Error(`create ${u.label}: ${error?.message}`);
    return data.user.id;
  };

  await seedAll(sql, ensureUser);
  await sql.end({ timeout: 5 });
}

main().then(
  () => process.exit(0),
  (err) => {
    console.error(err);
    process.exit(1);
  },
);
