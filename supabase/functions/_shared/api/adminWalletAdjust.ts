/**
 * Manual credit/debit by an admin (goodwill, refunds, corrections).
 * A reason is mandatory and goes to both the txn note and audit_logs.
 * The app sends a `requestId` (uuid) so a double-click can't adjust twice:
 * the txn id is manual_{requestId}, a primary key.
 */
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { sql } from '../services/db.ts';
import { lockWallet, postTxn, txnExists } from '../services/wallet.ts';
import { asObject, id, int, oneOf, str } from './validate.ts';

export async function adminWalletAdjust(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const uid = id(data, 'uid');
  const requestId = id(data, 'requestId');
  const amountPaise = int(data, 'amountPaise', -10000000, 10000000);
  if (amountPaise === 0) throw new ApiError('invalid-argument', 'Amount cannot be zero.');
  const kind = oneOf(data, 'kind', ['manual', 'refund'] as const);
  if (kind === 'refund' && amountPaise < 0) throw new ApiError('invalid-argument', 'A refund must be a credit.');
  const reason = str(data, 'reason', { max: 300 });

  const txnId = `manual_${requestId}`;
  return sql().begin(async (tx) => {
    const [user] = await tx`select 1 from users where id = ${uid}`;
    if (!user) throw new ApiError('not-found', 'Customer not found.');
    const balanceBefore = await lockWallet(tx, uid);
    if (await txnExists(tx, txnId)) return { balancePaise: balanceBefore, duplicate: true };

    const balancePaise = await postTxn(tx, balanceBefore, {
      txnId,
      uid,
      type: amountPaise > 0 ? 'credit' : 'debit',
      kind,
      amountPaise: Math.abs(amountPaise),
      ref: `admin:${adminUid}`,
      note: reason,
    });
    await audit(tx, adminUid, 'wallet_adjust', `wallets/${uid}`, `${amountPaise} paise: ${reason}`);
    return { balancePaise, duplicate: false };
  });
}
