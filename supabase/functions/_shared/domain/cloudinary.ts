/**
 * Cloudinary signed-upload signature. Pure: node:crypto only.
 *
 * Per Cloudinary docs: take every upload param except file, api_key,
 * resource_type and cloud_name, sort by key, join as "k=v&k=v", append the
 * API secret, SHA-1 it. The secret never leaves Cloud Functions; the app only
 * gets the signature, which is valid for exactly these params.
 */
import { createHash } from 'node:crypto';

export function cloudinarySignature(params: Record<string, string | number>, apiSecret: string): string {
  const toSign = Object.keys(params)
    .filter((k) => params[k] !== undefined && params[k] !== '')
    .sort()
    .map((k) => `${k}=${params[k]}`)
    .join('&');
  return createHash('sha1').update(toSign + apiSecret).digest('hex');
}
