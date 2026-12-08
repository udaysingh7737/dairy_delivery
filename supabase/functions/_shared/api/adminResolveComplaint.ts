/**
 * Admin resolves an open complaint. An optional refund goes through the same
 * wallet ledger as any other credit, with a deterministic txn id
 * (complaint_{orderId}_refund) so resolving twice can never refund twice.
 */
import { ApiError } from '../errors.ts';
import { Ctx, requireRole } from '../services/auth.ts';
import { audit } from '../services/audit.ts';
import { sql } from '../services/db.ts';
import { lockWallet, postTxn, txnExists } from '../services/wallet.ts';
import { asObject, id, int, str } from './validate.ts';

export async function adminResolveComplaint(ctx: Ctx, raw: unknown) {
  const adminUid = requireRole(ctx, 'admin');
  const data = asObject(raw);
  const orderId = id(data, 'orderId');
  const refundPaise = int(data, 'refundPaise', 0, 10000000);
  const note = str(data, 'resolutionNote', { max: 300 });

  return sql().begin(async (tx) => {
    const [complaint] = await tx`select uid, status from complaints where id = ${orderId} for update`;
    if (!complaint) throw new ApiError('not-found', 'Complaint not found.');
    if (complaint.status !== 'open') throw new ApiError('failed-precondition', 'This complaint was already resolved.');

    let balancePaise: number | null = null;
    if (refundPaise > 0) {
      const txnId = `complaint_${orderId}_refund`;
      const balanceBefore = await lockWallet(tx, complaint.uid as string);
      balancePaise = (await txnExists(tx, txnId))
        ? balanceBefore
        : await postTxn(tx, balanceBefore, {
            txnId,
            uid: complaint.uid as string,
            type: 'credit',
            kind: 'refund',
            amountPaise: refundPaise,
            ref: orderId,
            note: note || `Complaint refund: ${orderId}`,
          });
    }

    await tx`
      update complaints set status = 'resolved', refund_paise = ${refundPaise}, resolution_note = ${note},
        resolved_by = ${adminUid}, resolved_at = now()
      where id = ${orderId}`;
    await audit(tx, adminUid, 'resolve_complaint', `complaints/${orderId}`, `refund ${refundPaise} paise: ${note}`);
    return { refundPaise, balancePaise };
  });
}
