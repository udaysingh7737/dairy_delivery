/**
 * Streak update for one day, run by tick after lockout.
 * Each customer is one transaction; applyDay ignores a day already counted
 * (lastDate), and rewards are inserted with the primary key '{uid}_{milestone}',
 * so a re-run never double counts or double rewards.
 */
import { applyDay, Milestone, outcomeFor, StreakData } from '../domain/streak.ts';
import { IsoDate } from '../domain/time.ts';
import { json, Sql } from '../services/db.ts';
import { lockWallet, postTxn } from '../services/wallet.ts';
import { orderIdFor } from '../types.ts';

const REWARD_KIND: Record<Milestone, string> = { 7: 'badge', 30: 'free_curd', 90: 'wallet_credit' };
const WALLET_REWARD_PAISE = 10000; // ₹100 at 90 days

export async function updateStreaksForDate(q: Sql, date: IsoDate): Promise<number> {
  const customers = await q`select id from users where role = 'customer'`;
  let updated = 0;

  for (const customer of customers) {
    const uid = customer.id as string;
    const changed = await q.begin(async (tx) => {
      await tx`insert into streaks (uid) values (${uid}) on conflict (uid) do nothing`;
      const [row] = await tx`select current, best, last_date, badges from streaks where uid = ${uid} for update`;
      const streak: StreakData = { current: row.current, best: row.best, lastDate: row.lastDate, badges: row.badges };
      if (streak.lastDate && streak.lastDate >= date) return false;

      const [order] = await tx`select status, reason from orders where id = ${orderIdFor(date, uid)}`;
      const { streak: next, newMilestones } = applyDay(
        streak,
        date,
        outcomeFor(order ? { status: order.status as string, reason: order.reason as string | null } : null),
      );

      await tx`
        update streaks set current = ${next.current}, best = ${next.best}, last_date = ${next.lastDate},
          badges = ${json(tx, next.badges)}, updated_at = now() where uid = ${uid}`;

      for (const m of newMilestones) {
        // Primary key '{uid}_{m}': already given once, ever -> nothing inserted.
        const given = await tx`
          insert into rewards (id, uid, milestone, kind) values (${`${uid}_${m}`}, ${uid}, ${m}, ${REWARD_KIND[m]})
          on conflict (id) do nothing returning id`;
        if (given.length > 0 && m === 90) {
          const balance = await lockWallet(tx, uid);
          await postTxn(tx, balance, {
            txnId: `reward_${uid}_90`,
            uid,
            type: 'credit',
            kind: 'reward',
            amountPaise: WALLET_REWARD_PAISE,
            ref: `rewards/${uid}_90`,
            note: '90-day streak reward',
          });
        }
      }
      return true;
    });
    if (changed) updated++;
  }
  return updated;
}
