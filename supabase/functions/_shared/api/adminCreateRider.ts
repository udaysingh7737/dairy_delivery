/**
 * Creates (or reuses) the Auth user for a rider's phone, sets the rider role
 * and optionally assigns them to a route.
 */
import { addDays, istDate } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { createPhoneUser, setRole } from '../services/authAdmin.ts';
import { Sql, sql } from '../services/db.ts';
import { phoneEmail } from '../services/phoneAccount.ts';
import { asObject, id, str } from './validate.ts';

export async function adminCreateRider(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const name = str(data, 'name', { max: 80 });
  const phone = str(data, 'phone', { max: 20 });
  if (!/^\+91\d{10}$/.test(phone)) throw new ApiError('invalid-argument', 'Phone must look like +919000000011.');
  const routeId = data.routeId ? id(data, 'routeId') : null;

  const q = sql();
  // Phone accounts use an email derived from the number; older phone-only users are matched by phone (Auth stores it without the "+").
  const [found] = await q`select id, raw_app_meta_data ->> 'role' as role from auth.users where email = ${phoneEmail(phone)} or phone = ${phone.slice(1)}`;
  let uid: string;
  if (found) {
    if (found.role && found.role !== 'rider') throw new ApiError('already-exists', `This number is already a ${found.role}.`);
    uid = found.id as string;
    await setRole(uid, 'rider');
  } else {
    uid = await createPhoneUser(phone, name, 'rider');
  }

  await q`
    insert into users (id, role, name, phone, instructions, route_id)
    values (${uid}, 'rider', ${name}, ${phone}, '', ${routeId})
    on conflict (id) do update set role = 'rider', name = excluded.name, phone = excluded.phone, route_id = excluded.route_id`;
  if (routeId) await assignRiderToRoute(q, routeId, uid, str(data, 'routeName', { max: 60, optional: true }) || routeId);
  await audit(q, adminUid, 'create_rider', `users/${uid}`, `${name} ${phone}${routeId ? ` → ${routeId}` : ''}`);
  return { uid };
}

/**
 * Route owner change. Today's and tomorrow's open orders follow the route so
 * the new rider sees them (orders carry rider_id for the security rules).
 */
export async function assignRiderToRoute(q: Sql, routeId: string, riderId: string, routeName: string): Promise<void> {
  await q`
    insert into routes (id, name, rider_id, hub) values (${routeId}, ${routeName}, ${riderId}, 'Main hub')
    on conflict (id) do update set name = excluded.name, rider_id = excluded.rider_id`;
  const today = istDate(Date.now());
  await q`update orders set rider_id = ${riderId}
          where route_id = ${routeId} and date in ${q([today, addDays(today, 1)])} and status <> 'delivered'`;
}
