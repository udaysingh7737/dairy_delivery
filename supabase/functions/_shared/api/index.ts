/** The route table of the `api` Edge Function: POST /api/<name> runs handlers[name]. */
import { Ctx } from '../services/auth.ts';
import { addOnTomorrow } from './addOnTomorrow.ts';
import { adminAssignCustomer } from './adminAssignCustomer.ts';
import { adminCreateRider } from './adminCreateRider.ts';
import { adminResolveComplaint } from './adminResolveComplaint.ts';
import { adminResolveReview } from './adminResolveReview.ts';
import { adminUpdateRider } from './adminUpdateRider.ts';
import { adminUpdateSettings } from './adminUpdateSettings.ts';
import { adminUpsertOffer } from './adminUpsertOffer.ts';
import { adminUpsertProduct } from './adminUpsertProduct.ts';
import { adminWalletAdjust } from './adminWalletAdjust.ts';
import { changeSubscription } from './changeSubscription.ts';
import { createPaytmOrder } from './createPaytmOrder.ts';
import { createRechargeOrder } from './createRechargeOrder.ts';
import { createSubscription } from './createSubscription.ts';
import { getSyncAnchor } from './getSyncAnchor.ts';
import { getUploadSignature } from './getUploadSignature.ts';
import { raiseComplaint } from './raiseComplaint.ts';
import { demoRecharge } from './demoRecharge.ts';
import { registerCustomer } from './registerCustomer.ts';
import { riderReorderStops } from './riderReorderStops.ts';
import { submitDeliveryEvents } from './submitDeliveryEvents.ts';
import { verifyPaytmPayment } from './verifyPaytmPayment.ts';
import { verifyPayment } from './verifyPayment.ts';

export type Handler = (ctx: Ctx, data: unknown) => unknown | Promise<unknown>;

export const handlers: Record<string, Handler> = {
  // Customer
  registerCustomer,
  createSubscription,
  changeSubscription,
  addOnTomorrow,
  createRechargeOrder,
  verifyPayment,
  demoRecharge,
  createPaytmOrder,
  verifyPaytmPayment,
  raiseComplaint,
  // Rider
  getSyncAnchor,
  submitDeliveryEvents,
  riderReorderStops,
  // Rider + customer (photos)
  getUploadSignature,
  // Admin
  adminUpsertProduct,
  adminWalletAdjust,
  adminCreateRider,
  adminUpdateRider,
  adminAssignCustomer,
  adminUpsertOffer,
  adminUpdateSettings,
  adminResolveReview,
  adminResolveComplaint,
};
