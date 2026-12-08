import { applyCutoff } from '../domain/cutoff.ts';
import { introEligible, liveIntroOffer, normalizeAddress, Offer } from '../domain/offers.ts';
import { FreqType } from '../domain/schedule.ts';
import { addDays, istDate } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { json, sql } from '../services/db.ts';
import { loadContext, refreshUpcomingOrders } from '../services/materialize.ts';
import { asObject, date, id, int, oneOf } from './validate.ts';

export async function createSubscription(ctx: Ctx, raw: unknown) {
  const uid = requireRole(ctx, 'customer');
  const data = asObject(raw);
  const productId = id(data, 'productId');
  const qty = int(data, 'qty', 1, 10);
  const freqType = oneOf<FreqType>(data, 'freqType', ['daily', 'alternate', 'weekdays']);
  const days = freqType === 'weekdays' ? parseDays(data.days) : [];
  const requestedStart = date(data, 'startDate');

  const q = sql();
  const mctx = await loadContext(q);
  const product = mctx.products.get(productId);
  if (!product?.active) throw new ApiError('not-found', 'This product is not available.');

  // A subscription can't start on a day that is already locked.
  const { effectiveFrom, moved } = applyCutoff(requestedStart, mctx.nowMs, mctx.settings.cutoff);

  const today = istDate(mctx.nowMs);
  const [user] = await q`select address, device_id from users where id = ${uid}`;
  if (!user) throw new ApiError('failed-precondition', 'Please complete your profile first.');
  const existingSubs = await q`select 1 from subscriptions where uid = ${uid} limit 1`;
  const introOffers = await q`select * from offers where type = 'intro_price'`;

  // intro_price: first subscription only, one per household (address) and per phone (deviceId).
  const intro = liveIntroOffer(introOffers as unknown as Offer[], today);
  let introOfferId: string | null = null;
  const addressKey = normalizeAddress((user.address?.text as string | undefined) ?? '');
  const deviceId = (user.deviceId as string | null) ?? null;
  if (intro) {
    const byAddress = addressKey ? await q`select 1 from offer_redemptions where offer_id = ${intro.id} and address_key = ${addressKey} limit 1` : [];
    const byDevice = deviceId ? await q`select 1 from offer_redemptions where offer_id = ${intro.id} and device_id = ${deviceId} limit 1` : [];
    const eligible = introEligible({
      isFirstSubscription: existingSubs.length === 0,
      addressAlreadyUsed: byAddress.length > 0,
      deviceAlreadyUsed: byDevice.length > 0,
    });
    if (eligible) introOfferId = intro.id;
  }

  const subscriptionId = await q.begin(async (tx) => {
    const [sub] = await tx`
      insert into subscriptions (uid, product_id, qty, freq, start_date, intro_offer_id)
      values (${uid}, ${productId}, ${qty}, ${json(tx, { type: freqType, days })}, ${effectiveFrom}, ${introOfferId})
      returning id`;
    if (introOfferId) {
      // address_key/device_id are additions to offer_redemptions, for the abuse guard lookups above.
      await tx`
        insert into offer_redemptions (id, offer_id, uid, count, total_discount_paise, address_key, device_id)
        values (${`${introOfferId}_${uid}`}, ${introOfferId}, ${uid}, 0, 0, ${addressKey}, ${deviceId})
        on conflict (id) do nothing`;
    }
    return sub.id as string;
  });

  await refreshUpcomingOrders(q, uid, today, addDays(today, 1), mctx);
  return { subscriptionId, effectiveFrom, moved, introApplied: !!introOfferId };
}

function parseDays(value: unknown): number[] {
  if (!Array.isArray(value) || value.length === 0 || !value.every((d) => Number.isInteger(d) && d >= 1 && d <= 7)) {
    throw new ApiError('invalid-argument', 'Pick at least one weekday (1 = Mon … 7 = Sun).');
  }
  return [...new Set(value as number[])].sort();
}
