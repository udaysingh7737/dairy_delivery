/**
 * Edits an existing rider's name and/or phone number.
 *
 * Unlike adminCreateRider (which looks a rider up BY phone, and makes a new
 * account if that phone is unknown), this edits one already-known uid — so
 * changing the phone repoints the same account instead of creating a second one.
 */
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { updatePhoneUser } from '../services/authAdmin.ts';
import { sql } from '../services/db.ts';
import { asObject, id, str } from './validate.ts';

export async function adminUpdateRider(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const uid = id(data, 'uid');
  const name = str(data, 'name', { max: 80 });
  const phone = str(data, 'phone', { max: 20 });
  if (!/^\+91\d{10}$/.test(phone)) throw new ApiError('invalid-argument', 'Phone must look like +919000000011.');

  const q = sql();
  const [row] = await q`select role, phone from users where id = ${uid}`;
  if (!row || row.role !== 'rider') throw new ApiError('not-found', 'Rider not found.');
  const phoneChanged = phone !== row.phone;

  if (phoneChanged) {
    const [clash] = await q`select id from users where phone = ${phone} and id <> ${uid}`;
    if (clash) throw new ApiError('already-exists', 'Another account already uses that number.');
  }

  // Auth (login email) and the `users` row must agree, or the rider would sign
  // in under the old number but see the new one everywhere in the app.
  await updatePhoneUser(uid, { phone: phoneChanged ? phone : undefined, name });
  await q`update users set name = ${name}, phone = ${phone} where id = ${uid}`;
  await audit(q, adminUid, 'update_rider', `users/${uid}`, `${name} ${phone}`);
  return { uid };
}
