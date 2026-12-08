import { DUMMY_MID } from './services/paytm.ts';
import { env } from './env.ts';

// Set with `supabase secrets set` (see README). None of these ever reach the Flutter apps,
// except the public Razorpay key id, the Paytm MID and Cloudinary api key, which the SDKs
// need and which are not secret.
export const secrets = {
  razorpayKeyId: () => env('RAZORPAY_KEY_ID'),
  razorpayKeySecret: () => env('RAZORPAY_KEY_SECRET'),
  razorpayWebhookSecret: () => env('RAZORPAY_WEBHOOK_SECRET'),
  // Demo mode by default, same as Razorpay above: no real Paytm account yet.
  paytmMid: () => env('PAYTM_MID', DUMMY_MID),
  paytmMerchantKey: () => env('PAYTM_MERCHANT_KEY', ''),
  paytmWebsite: () => env('PAYTM_WEBSITE', 'WEBSTAGING'),
  cloudinaryCloudName: () => env('CLOUDINARY_CLOUD_NAME'),
  cloudinaryApiKey: () => env('CLOUDINARY_API_KEY'),
  cloudinaryApiSecret: () => env('CLOUDINARY_API_SECRET'),
  anchorSecret: () => env('ANCHOR_HMAC_SECRET'),
  tickSecret: () => env('TICK_SECRET'),
};
