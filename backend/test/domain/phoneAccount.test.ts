import { normalizePhone, phoneEmail, phoneFromEmail } from '../../../supabase/functions/_shared/services/phoneAccount.ts';

test('any common way of typing an Indian mobile number gives the same +91 number', () => {
  expect(normalizePhone('9810000003')).toBe('+919810000003');
  expect(normalizePhone('98100 00003')).toBe('+919810000003');
  expect(normalizePhone('+91 98100-00003')).toBe('+919810000003');
  expect(normalizePhone('919810000003')).toBe('+919810000003');
});

test('numbers that are not a 10-digit mobile are rejected', () => {
  expect(normalizePhone('')).toBeNull();
  expect(normalizePhone('12345')).toBeNull();
  expect(normalizePhone('+1 415 555 0100')).toBeNull();
  expect(normalizePhone('98100000031')).toBeNull();
});

test('the account email round-trips to the phone, and only to a real phone account', () => {
  const email = phoneEmail('+919000000001');
  expect(email).toBe('p919000000001@phone.dairy.test');
  expect(phoneFromEmail(email)).toBe('+919000000001');
  expect(phoneFromEmail('admin@dairy.test')).toBeNull();
  expect(phoneFromEmail(null)).toBeNull();
  // a look-alike on another domain must not count as a phone account
  expect(phoneFromEmail('p919000000001@evil.test')).toBeNull();
});
