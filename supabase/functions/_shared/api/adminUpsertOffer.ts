import { OfferType } from '../domain/offers.ts';
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { json, sql } from '../services/db.ts';
import { asObject, bool, date, id, int, oneOf, str } from './validate.ts';

export async function adminUpsertOffer(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const type = oneOf<OfferType>(data, 'type', ['recharge_bonus', 'intro_price']);
  const p = asObject(data.params);
  // Only the params each type understands are stored, all integer paise/days.
  const params =
    type === 'recharge_bonus'
      ? { minRechargePaise: int(p, 'minRechargePaise', 100, 10000000), bonusPaise: int(p, 'bonusPaise', 1, 1000000) }
      : { days: int(p, 'days', 1, 90), unitPricePaise: int(p, 'unitPricePaise', 0, 1000000) };
  const startDate = date(data, 'startDate');
  const endDate = date(data, 'endDate');
  if (endDate < startDate) throw new ApiError('invalid-argument', 'End date must be after start date.');

  const offerId = data.id ? id(data, 'id') : crypto.randomUUID();
  const title = str(data, 'title', { max: 100 });
  const newCustomersOnly = bool(data, 'newCustomersOnly', type === 'intro_price');
  const perCustomerLimit = int(data, 'perCustomerLimit', 0, 1000);
  const active = bool(data, 'active', true);

  const q = sql();
  await q`
    insert into offers (id, type, title, params, new_customers_only, start_date, end_date, per_customer_limit, active)
    values (${offerId}, ${type}, ${title}, ${json(q, params)}, ${newCustomersOnly}, ${startDate}, ${endDate}, ${perCustomerLimit}, ${active})
    on conflict (id) do update set type = excluded.type, title = excluded.title, params = excluded.params,
      new_customers_only = excluded.new_customers_only, start_date = excluded.start_date, end_date = excluded.end_date,
      per_customer_limit = excluded.per_customer_limit, active = excluded.active`;
  await audit(q, adminUid, 'upsert_offer', `offers/${offerId}`, title);
  return { id: offerId };
}
