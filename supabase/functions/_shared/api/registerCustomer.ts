/**
 * First call after a new customer's first phone login. Creates the customer profile, wallet
 * and streak, and sets the `customer` role in app_metadata (the app must then
 * refresh its session to get a token carrying the role). The one handler that
 * accepts a caller with no role yet.
 */
import { ApiError } from '../errors.ts';
import { Ctx } from '../services/auth.ts';
import { setRole } from '../services/authAdmin.ts';
import { json, sql } from '../services/db.ts';
import { phoneFromEmail } from '../services/phoneAccount.ts';
import { asObject, optionalNumber, str } from './validate.ts';

export async function registerCustomer(ctx: Ctx, raw: unknown) {
  if (ctx.role && ctx.role !== 'customer') throw new ApiError('permission-denied', 'This number is registered as staff.');
  // The number is taken from the account, never from the request: a client can't register someone else's number.
  const phone = phoneFromEmail(ctx.email);
  if (!phone) throw new ApiError('failed-precondition', 'Sign in with your phone number first.');

  const data = asObject(raw);
  const name = str(data, 'name', { max: 80 });
  const address = {
    text: str(data, 'addressText', { max: 300 }),
    lat: optionalNumber(data, 'lat'),
    lng: optionalNumber(data, 'lng'),
  };
  const instructions = str(data, 'instructions', { max: 300, optional: true });
  const deviceId = str(data, 'deviceId', { max: 128, optional: true }) || null;

  const q = sql();
  await q.begin(async (tx) => {
    // Re-registering only updates the profile; route assignment stays.
    await tx`
      insert into users (id, role, name, phone, address, instructions, device_id)
      values (${ctx.uid}, 'customer', ${name}, ${phone}, ${json(tx, address)}, ${instructions}, ${deviceId})
      on conflict (id) do update set
        name = excluded.name, phone = excluded.phone, address = excluded.address,
        instructions = excluded.instructions, device_id = excluded.device_id`;
    await tx`insert into wallets (uid) values (${ctx.uid}) on conflict (uid) do nothing`;
    await tx`insert into streaks (uid) values (${ctx.uid}) on conflict (uid) do nothing`;
  });

  if (ctx.role !== 'customer') await setRole(ctx.uid, 'customer');
  return { uid: ctx.uid, refreshToken: ctx.role !== 'customer' };
}
