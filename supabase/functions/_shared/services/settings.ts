import { OpsSettings } from '../types.ts';
import { Sql } from './db.ts';

/** Used if the settings row is ever missing (the migration inserts one). */
export const DEFAULT_SETTINGS: OpsSettings = {
  cutoff: '20:00',
  lockout: '07:00',
  windowStart: '05:00',
  lowBalanceDays: 2,
};

export async function getSettings(q: Sql): Promise<OpsSettings> {
  const [row] = await q`select cutoff, lockout, window_start, low_balance_days from settings where id = 'ops'`;
  return { ...DEFAULT_SETTINGS, ...(row ?? {}) } as OpsSettings;
}
