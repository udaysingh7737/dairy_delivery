/**
 * Paytm over plain HTTPS (no SDK), mirroring razorpay.ts: generate a
 * transaction token to start checkout, then verify the result before crediting.
 *
 * Paytm's checksum (their "PaytmChecksum" algorithm, unchanged for years):
 * sort the params, join as "k=v|k=v|...", append a random salt, SHA-256 the
 * string, append the salt to the hash, then AES-128-CBC encrypt with the
 * merchant key (fixed IV below) and base64 it. Verifying reverses this and
 * compares the hash.
 */
import { createCipheriv, createDecipheriv, createHash, randomBytes } from 'node:crypto';

/** With this MID we don't call Paytm at all (same demo mode as Razorpay's DUMMY_KEY_ID). */
export const DUMMY_MID = 'PAYTM_DEMO_MID';

// Paytm's checksum library uses this fixed IV for every merchant.
const IV = '@@@@&&&&####$$$$';

function paramString(params: Record<string, string>): string {
  return Object.keys(params)
    .filter((k) => params[k] !== undefined && params[k] !== null && params[k] !== '')
    .sort()
    .map((k) => `${k}=${params[k]}`)
    .join('|');
}

export function generateChecksum(params: Record<string, string>, merchantKey: string): string {
  const salt = randomBytes(2).toString('hex'); // 4 hex chars, like Paytm's reference implementation
  const hash = createHash('sha256').update(`${paramString(params)}|${salt}`).digest('hex');
  const cipher = createCipheriv('aes-128-cbc', Buffer.from(merchantKey), Buffer.from(IV));
  return cipher.update(hash + salt, 'utf8', 'base64') + cipher.final('base64');
}

export function verifyChecksum(params: Record<string, string>, merchantKey: string, checksum: string): boolean {
  let decrypted: string;
  try {
    const decipher = createDecipheriv('aes-128-cbc', Buffer.from(merchantKey), Buffer.from(IV));
    decrypted = decipher.update(checksum, 'base64', 'utf8') + decipher.final('utf8');
  } catch {
    return false; // malformed checksum, not a matching one
  }
  const salt = decrypted.slice(-4);
  const hash = decrypted.slice(0, -4);
  const expected = createHash('sha256').update(`${paramString(params)}|${salt}`).digest('hex');
  return expected === hash;
}

/**
 * Step 1: get a transaction token for the app's checkout widget. The real
 * call needs a live staging MID + merchant key to test against, which this
 * project doesn't have yet — until then every order stays in demo mode.
 */
export async function createPaytmTxnToken(
  mid: string,
  merchantKey: string,
  website: string,
  orderId: string,
  amountPaise: number,
  uid: string,
): Promise<string> {
  if (mid === DUMMY_MID) return `txn_dummy_${orderId}`;
  const body = {
    requestType: 'Payment',
    mid,
    websiteName: website,
    orderId,
    txnAmount: { value: (amountPaise / 100).toFixed(2), currency: 'INR' },
    userInfo: { custId: uid },
  };
  const checksum = generateChecksum({ requestType: body.requestType, mid, websiteName: website, orderId, custId: uid }, merchantKey);
  const res = await fetch(`https://securegw-stage.paytm.in/theia/api/v1/initiateTransaction?mid=${mid}&orderId=${orderId}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ body, head: { signature: checksum } }),
  });
  if (!res.ok) throw new Error(`Paytm initiateTransaction failed: ${res.status} ${await res.text()}`);
  const json = (await res.json()) as { body: { resultInfo: { resultStatus: string; resultMsg: string }; txnToken?: string } };
  if (json.body.resultInfo.resultStatus !== 'S' || !json.body.txnToken) {
    throw new Error(`Paytm initiateTransaction error: ${json.body.resultInfo.resultMsg}`);
  }
  return json.body.txnToken;
}
