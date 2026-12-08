/**
 * Phone numbers as accounts, WITHOUT an SMS provider.
 *
 * Supabase's phone login needs a paid SMS provider, which this project doesn't have.
 * So each phone number maps to an ordinary Auth user whose email is derived from the
 * number ("p919000000001@phone.dairy.test"). The `phone-login` function signs that user in
 * after checking the demo OTP. Pure helpers only: no database, no network.
 */

export const PHONE_EMAIL_DOMAIN = 'phone.dairy.test';

/** "98100 00003", "+91 9810000003" or "919810000003" → "+919810000003"; anything else → null. */
export function normalizePhone(input: string): string | null {
  const digits = input.replace(/\D/g, '');
  if (digits.length === 10) return `+91${digits}`;
  if (digits.length === 12 && digits.startsWith('91')) return `+${digits}`;
  return null;
}

/** "+919000000001" → "p919000000001@phone.dairy.test" */
export function phoneEmail(phoneE164: string): string {
  return `p${phoneE164.slice(1)}@${PHONE_EMAIL_DOMAIN}`;
}

/** The reverse, so the server (not the client) decides which number an account has. */
export function phoneFromEmail(email: string | null | undefined): string | null {
  const m = /^p(\d{12})@phone\.dairy\.test$/.exec(email ?? '');
  return m ? `+${m[1]}` : null;
}
