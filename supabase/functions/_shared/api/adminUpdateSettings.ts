import { parseHHmm } from '../domain/time.ts';
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { sql } from '../services/db.ts';
import { asObject, int, time } from './validate.ts';

export async function adminUpdateSettings(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const settings = {
    cutoff: time(data, 'cutoff'),
    lockout: time(data, 'lockout'),
    windowStart: time(data, 'windowStart'),
    lowBalanceDays: int(data, 'lowBalanceDays', 1, 14),
  };
  // The delivery window must be a real morning window, and the cutoff must
  // come after it (cutoff is for tomorrow, the window is today).
  if (parseHHmm(settings.windowStart) >= parseHHmm(settings.lockout)) {
    throw new ApiError('invalid-argument', 'Window start must be before lockout.');
  }
  if (parseHHmm(settings.cutoff) <= parseHHmm(settings.lockout)) {
    throw new ApiError('invalid-argument', 'Cutoff must be after lockout.');
  }
  const q = sql();
  await q`
    insert into settings (id, cutoff, lockout, window_start, low_balance_days)
    values ('ops', ${settings.cutoff}, ${settings.lockout}, ${settings.windowStart}, ${settings.lowBalanceDays})
    on conflict (id) do update set cutoff = excluded.cutoff, lockout = excluded.lockout,
      window_start = excluded.window_start, low_balance_days = excluded.low_balance_days`;
  await audit(q, adminUid, 'update_settings', 'settings/ops', JSON.stringify(settings));
  return settings;
}
