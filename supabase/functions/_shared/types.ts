/**
 * Row shapes (CLAUDE.md "Database tables"), as camelCase after the driver's
 * column transform. Fields marked "addition" are explained where used.
 */
import { OrderItem } from './domain/pricing.ts';
import { IsoDate } from './domain/time.ts';

export type Role = 'customer' | 'rider' | 'admin';

export type OrderStatus =
  | 'scheduled'
  | 'skipped'
  | 'paused'
  | 'skipped_low_balance'
  | 'delivered'
  | 'not_delivered'
  | 'needs_review';

export type NotDeliveredReason = 'customer_unavailable' | 'gate_locked' | 'address_not_found' | 'missed_delivery_window';

/** missed_delivery_window is system-only: riders can't pick it. */
export const RIDER_REASONS: NotDeliveredReason[] = ['customer_unavailable', 'gate_locked', 'address_not_found'];

/** Statuses after which nothing may rebuild or re-price the order. */
export const OUTCOME_STATUSES: OrderStatus[] = ['delivered', 'not_delivered', 'needs_review', 'skipped_low_balance'];

export interface Address {
  text: string;
  lat: number | null;
  lng: number | null;
}

export interface UserDoc {
  role: Role;
  name: string;
  phone: string;
  address: Address | null;
  instructions: string;
  routeId: string | null;
  stopSeq: number | null;
  deviceId?: string | null;
}

export interface ProductDoc {
  name: string;
  unit: string;
  pricePaise: number;
  active: boolean;
  returnableBottle: boolean;
  sortOrder: number;
}

export interface RouteDoc {
  name: string;
  riderId: string | null;
  hub: string;
}

export interface Proof {
  photoUrl: string | null;
  lat: number | null;
  lng: number | null;
  gpsTimeMs: number | null;
  estTimeMs: number | null;
}

export interface OrderDoc {
  date: IsoDate;
  uid: string;
  customerName: string;
  address: Address | null;
  instructions: string;
  routeId: string | null;
  riderId: string | null;
  stopSeq: number | null;
  items: OrderItem[];
  totalPaise: number;
  status: OrderStatus;
  reason: NotDeliveredReason | null;
  proof: Proof | null;
  locked: boolean;
  /** Addition: what the rider reported when the order went to needs_review. */
  review?: { action: string; reason: string | null; why: string; eventId: string } | null;
}

export interface OpsSettings {
  cutoff: string;
  lockout: string;
  windowStart: string;
  lowBalanceDays: number;
}

/** orders.id is '{date}_{uid}': one order per customer per day. */
export function orderIdFor(date: IsoDate, uid: string): string {
  return `${date}_${uid}`;
}
