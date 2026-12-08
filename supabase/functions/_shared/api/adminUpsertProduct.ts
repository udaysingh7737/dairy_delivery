import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { sql } from '../services/db.ts';
import { asObject, bool, id, int, str } from './validate.ts';

/**
 * Price changes reach tomorrow's order on the next tick only if it isn't
 * locked yet; a locked order keeps the price the customer was shown.
 */
export async function adminUpsertProduct(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const productId = data.id ? id(data, 'id') : crypto.randomUUID();
  const p = {
    name: str(data, 'name', { max: 80 }),
    unit: str(data, 'unit', { max: 40 }),
    pricePaise: int(data, 'pricePaise', 0, 10000000),
    active: bool(data, 'active', true),
    returnableBottle: bool(data, 'returnableBottle', false),
    sortOrder: int(data, 'sortOrder', 0, 10000),
  };
  const q = sql();
  await q`
    insert into products (id, name, unit, price_paise, active, returnable_bottle, sort_order)
    values (${productId}, ${p.name}, ${p.unit}, ${p.pricePaise}, ${p.active}, ${p.returnableBottle}, ${p.sortOrder})
    on conflict (id) do update set name = excluded.name, unit = excluded.unit, price_paise = excluded.price_paise,
      active = excluded.active, returnable_bottle = excluded.returnable_bottle, sort_order = excluded.sort_order`;
  await audit(q, adminUid, 'upsert_product', `products/${productId}`, `${p.name} @ ${p.pricePaise} paise`);
  return { id: productId };
}
