/**
 * Razorpay → us, server to server. This is the safety net when the app dies
 * between paying and calling verifyPayment: the money is still credited.
 * No JWT here (Razorpay has none); the signature header is the authentication.
 */
import { secrets } from '../_shared/secrets.ts';
import { sql } from '../_shared/services/db.ts';
import { verifyWebhookSignature } from '../_shared/services/razorpay.ts';
import { creditRecharge } from '../_shared/services/wallet.ts';
import { Buffer } from 'node:buffer';

Deno.serve(async (req) => {
  // The signature is over the exact bytes Razorpay sent, so read the raw body first.
  const raw = Buffer.from(await req.arrayBuffer());
  const signature = req.headers.get('X-Razorpay-Signature') ?? '';
  if (req.method !== 'POST' || !verifyWebhookSignature(raw, signature, secrets.razorpayWebhookSecret())) {
    return new Response('bad signature', { status: 400 });
  }

  const body = JSON.parse(raw.toString('utf8'));
  const event = body?.event as string | undefined;
  const payment = body?.payload?.payment?.entity as { id?: string; order_id?: string } | undefined;
  if ((event === 'payment.captured' || event === 'order.paid') && payment?.id && payment.order_id) {
    const q = sql();
    const known = await q`select 1 from payment_orders where id = ${payment.order_id}`;
    if (known.length > 0) {
      const result = await creditRecharge(q, payment.order_id, payment.id);
      console.log('webhook credit', payment.order_id, JSON.stringify(result));
    }
  }
  // Always 200 for a valid signature so Razorpay doesn't keep retrying events we ignore.
  return new Response('ok', { status: 200 });
});
