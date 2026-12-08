import { Q } from './db.ts';

/** Who changed what and why. Written for every admin action that touches money or orders. Pass a transaction to make it atomic with the change. */
export async function audit(q: Q, actorUid: string, action: string, target: string, reason: string): Promise<void> {
  await q`insert into audit_logs (actor_uid, action, target, reason) values (${actorUid}, ${action}, ${target}, ${reason})`;
}
