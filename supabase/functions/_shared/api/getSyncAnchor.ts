/**
 * Called by the rider app when online (shift start, and whenever it can).
 * The app sends its elapsedRealtime + bootCount at this moment; we sign them
 * together with server time so offline taps can later be placed on the
 * server's clock (see domain/lockout.ts).
 */
import { signAnchor } from '../domain/lockout.ts';
import { istDate } from '../domain/time.ts';
import { secrets } from '../secrets.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { asObject, int } from './validate.ts';

export function getSyncAnchor(ctx: Ctx, raw: unknown) {
  const riderId = requireRole(ctx, 'rider');
  const data = asObject(raw);
  const serverTimeMs = Date.now();
  const unsigned = {
    serverTimeMs,
    riderId,
    date: istDate(serverTimeMs),
    elapsedMs: int(data, 'elapsedMs', 0, Number.MAX_SAFE_INTEGER),
    bootCount: int(data, 'bootCount', 0, Number.MAX_SAFE_INTEGER),
  };
  return { ...unsigned, sig: signAnchor(unsigned, secrets.anchorSecret()) };
}
