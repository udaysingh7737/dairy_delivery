# Dairy Delivery — Project Spec for Claude Code

Read this whole file before any task. It is the single source of truth for business rules.
If a prompt conflicts with this file, stop and ask.

## What we are building
Daily milk subscription business. Deliveries 05:00–07:00 IST. Three roles share ONE Supabase backend:
- `apps/customer_app` (Flutter Android) — subscriptions, skips, wallet, calendar, streaks
- `apps/rider_app` (Flutter Android) — morning route, offline-first delivery marking
- `apps/admin_panel` (Flutter Web, Firebase Hosting) — products, customers, demand, riders, offers, settings
- `supabase/` (Postgres schema + RLS in `migrations/`, Edge Functions in `functions/`, TypeScript on Deno) — ALL business logic

**Backend = Supabase (free plan).** (Changed from Firebase on 2026-12-07: Cloud Functions need the paid Blaze plan, which the author cannot use.) Supabase gives us Postgres, Auth (phone OTP + email/password), Realtime and Edge Functions. Pick the **Mumbai (ap-south-1)** region for the project. **No Firebase backend services are used.** The only Firebase product still in use is **Firebase Hosting** (free Spark plan) for the admin web panel, project `milk-dairy-ed3c5`. All photos go to **Cloudinary** (see below), no Supabase Storage.

## Non-negotiable rules
1. **Money is integer paise** everywhere (`int` in Dart, `number` integer in TS). Never doubles.
2. **All dates are IST business dates as `YYYY-MM-DD` strings.** Never use device time for business decisions. Use the helpers in `functions/src/domain/time.ts` (server) and `packages/shared/lib/time/ist.dart` (display only).
3. **Clients never write business data directly.** Orders, wallets, wallet_txns, offers, streaks, rewards, demand, settings are written ONLY by Edge Functions (which use the service-role key; RLS gives clients SELECT only). Clients call them with `supabase.functions.invoke('api/<name>')` from `supabase_flutter` (no Dio). The one client write: a user updating their own `name, address, instructions`.
4. **Every money movement is idempotent** via deterministic primary keys inserted inside a database transaction (a second insert hits the primary key and is treated as "already done"; the wallet row is locked with `SELECT … FOR UPDATE`):
   - delivery charge: `wallet_txns/{orderId}_charge`
   - recharge credit: `wallet_txns/{razorpayPaymentId}_credit`, bonus: `wallet_txns/{razorpayPaymentId}_bonus`
   - reward credit: `wallet_txns/reward_{uid}_{milestone}`
   - rider events: `delivery_events.id = eventId` stores the processed result; a repeat returns it unchanged.
5. **Not delivered = never charged.**
6. Roles come from Supabase Auth `app_metadata.role` (`'customer'|'rider'|'admin'`), set only by Edge Functions/seed with the service-role key (users cannot edit `app_metadata`). Every function checks the role; RLS policies read it from the JWT.
7. Keep code simple and readable — the author must explain all of it in a live interview. Hand-written `fromMap/toMap` model classes, no freezed/json_serializable. Comment the WHY of business rules. SQL is plain and commented; no ORM.

## Settings (`settings/ops`, admin-editable)
`{ cutoff: "20:00", lockout: "07:00", windowStart: "05:00", lowBalanceDays: 2 }`

## Cutoff rule
`firstEditableDate(now) = nowIST < cutoff ? today+1 : today+2`.
Any skip/pause/qty change/add-on targeting a date earlier than that is moved to `firstEditableDate` (add-on: rejected after cutoff). API handlers return `{ effectiveFrom }` and the app shows e.g. "It's past 8:00 PM — tomorrow's order is locked. Your skip applies from Wed, 9 Dec."

## Database tables (Postgres, `public` schema)
Columns are `snake_case` (e.g. `price_paise`); the Dart models map them by hand. Business dates are `text` in `YYYY-MM-DD` (so they compare lexically); instants are `timestamptz`. Nested values (`address`, `items`, `proof`, `freq`, `pauses`, `skips`, `qty_changes`, `params`, `result`) are `jsonb` keeping the shapes below. User ids are Supabase Auth UUIDs; other ids are `text` (deterministic where listed).

The tables below keep the original names; `{…}` in the first column is the primary key (`id`, or `uid`/`date` where the key is a person/day). Field names are the camelCase originals: store them as `snake_case` columns. Extra columns added by the implementation are explained in the migration comments.

| Table / primary key | Fields |
|---|---|
| `users/{uid}` | role, name, phone, address{text,lat,lng}, instructions, routeId, stopSeq, deviceId, createdAt |
| `products/{id}` | name, unit, pricePaise, active, returnableBottle, sortOrder |
| `subscriptions/{id}` | uid, productId, qty, freq{type:'daily'|'alternate'|'weekdays', days:int[] (1=Mon..7=Sun)}, startDate, pauses[{from,to}], skips[date], qtyChanges[{qty,from}], status:'active'|'cancelled', createdAt |
| `orders/{date}_{uid}` | date, uid, customerName, address, instructions, routeId, riderId, stopSeq, items[{productId,name,unit,qty,unitPaise,offerPaise,source:'sub'|'addon'|'reward'}], totalPaise, status, reason, proof{photoUrl,lat,lng,gpsTimeMs,estTimeMs}, locked, updatedAt |
| `routes/{id}` | name, riderId, hub |
| `wallets/{uid}` | balancePaise, updatedAt |
| `wallet_txns/{id}` | uid, type:'credit'|'debit', kind:'recharge'|'bonus'|'delivery'|'manual'|'reward'|'refund', amountPaise, balanceAfter, ref, note, createdAt |
| `payment_orders/{rzpOrderId}` | uid, amountPaise, offerId, bonusPaise, status:'created'|'paid' |
| `offers/{id}` | type:'recharge_bonus'|'intro_price', title, params, newCustomersOnly, startDate, endDate, perCustomerLimit, active |
| `offer_redemptions/{offerId}_{uid}` | offerId, uid, count, totalDiscountPaise |
| `streaks/{uid}` | current, best, lastDate, badges[] |
| `rewards/{uid}_{milestone}` | milestone, kind, createdAt |
| `delivery_events/{eventId}` | orderId, riderId, action, result, processedAt |
| `demand/{date}` | items{productId:{name,qty}}, locked, lockedAt |
| `audit_logs/{id}` | actorUid, action, target, reason, createdAt |

Order statuses: `scheduled | skipped | paused | skipped_low_balance | delivered | not_delivered | needs_review`.
Not-delivered reasons: `customer_unavailable | gate_locked | address_not_found | missed_delivery_window` (last one is system-only).

**One source of truth:** a rider route = `orders where routeId==X and date==today and status in [scheduled, delivered, not_delivered, needs_review]` ordered by stopSeq. Demand = sum of tomorrow's `scheduled` orders. Calendar = customer's orders. Never store a second copy of stops.

## Edge Functions (Supabase, Deno/TypeScript)
- Domain (pure, unit-tested, no database imports): `supabase/functions/_shared/domain/{time,schedule,cutoff,pricing,offers,streak,lockout,cloudinary}.ts`. Services in `_shared/services/` use the `postgres` driver over `SUPABASE_DB_URL` so multi-statement work is one real transaction.
- One Edge Function `api` routes `POST /functions/v1/api/<name>` to handlers in `_shared/api/` (JWT checked with `auth.getUser`): `createSubscription`, `changeSubscription` (skip|pause|qty|cancel), `addOnTomorrow`, `createRechargeOrder`, `verifyPayment`, `getSyncAnchor`, `getUploadSignature`, `submitDeliveryEvents`, `adminUpsertProduct`, `adminWalletAdjust` (reason required), `adminCreateRider`, `adminAssignCustomer`, `adminUpsertOffer`, `adminUpdateSettings`, `adminResolveReview`, `registerCustomer`.
- Edge Function `razorpay-webhook` (no JWT; verifies `X-Razorpay-Signature` with the webhook secret).
- Edge Function `tick`, called every 5 min by `pg_cron` + `pg_net` with a secret header (business times are IST, computed in code), each step idempotent:
  1. ensure orders exist for today and tomorrow (materialize from subscriptions)
  2. (push notifications are cut on the free plan; the customer app shows a low-balance banner itself: balance < lowBalanceDays × daily cost)
  3. after cutoff: lock tomorrow; orders the wallet can't cover → `skipped_low_balance`; write `demand/{tomorrow}` locked
  4. after lockout: today's `scheduled` → `not_delivered/missed_delivery_window` (no charge); then update streaks for today
- Secrets via `supabase secrets set` (read with `Deno.env.get`): `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`, `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`, `ANCHOR_HMAC_SECRET`, `TICK_SECRET`. Never in Flutter. The Flutter apps only get the Supabase URL + anon (publishable) key.
- Push notifications (FCM) are **not part of the free-plan build**; the apps show the same information in-app from live data. (Cut, listed in README.)

## Photos → Cloudinary (signed uploads)
- Handler `getUploadSignature({ kind: 'proof'|'complaint', refId })`: checks role (proof → rider assigned to that order's route; complaint → order owner). Returns `{ cloudName, apiKey, timestamp, signature, folder, publicId }` where `folder = dairy/{kind}`, `publicId = refId` (rider: the eventId). Signature = SHA-1 of the sorted params + API secret, per Cloudinary docs. API secret never leaves functions.
- Flutter uploads with a plain multipart POST (`http` package) to `https://api.cloudinary.com/v1_1/{cloudName}/image/upload`, compressing the image first (≤ 1280 px, quality 70). Stores `secure_url`.
- Because `publicId = eventId`, re-uploading the same event's photo after a failed sync overwrites the same image — no duplicates.
- Offline: photo stays as a local file; at sync time the app gets a fresh signature, uploads, then sends the event with `photoUrl`. If the photo upload keeps failing, the event is still sent with GPS + time evidence (photo optional).

## Offline rider sync (key part of the assessment)
- `getSyncAnchor` returns `{serverTimeMs, riderId, date, sig}` where sig = HMAC-SHA256 with a server secret.
- Android MethodChannel `dairy/clock` returns `elapsedRealtime` (ms since boot) and `bootCount` (Settings.Global.BOOT_COUNT).
- Each tap → Drift `pending_events` row: eventId (uuid v4 at tap time), orderId, action, reason, photoLocalPath, photoUrl, lat, lng, gpsTimeMs, elapsedMs, bootCount, anchorJson, state.
- Sync loop (connectivity change, app resume, every 30 s): upload photos to Cloudinary → `submitDeliveryEvents(batch)` → mark rows done on `ok`/`duplicate`.
- Server: if `delivery_events/{eventId}` exists → return stored result. Verify anchor sig. `est = anchor.serverTimeMs + (elapsedMs − anchor.elapsedMs)`. If server-now < lockout → accept. Else accept only if same bootCount AND est < lockout AND |gpsTimeMs − est| ≤ 120 s AND sync within 6 h of anchor; an accepted late Delivered overrides `missed_delivery_window` and charges. Otherwise → `needs_review` (no charge, admin decides).

## Offers
- `recharge_bonus`: params {minRechargePaise:200000, bonusPaise:10000}; perCustomerLimit 1. Bonus returned by `createRechargeOrder` before payment; credited as a separate `bonus` txn after verification.
- `intro_price`: params {days:7, unitPricePaise:100}; newCustomersOnly; applied by pricing at charge time for first 7 delivered days of first subscription; saving stored as `offerPaise` on the item and shown on the txn note. Abuse guard: one per normalized address and per deviceId.

## Streaks
Evaluated per customer per day after lockout. delivered → +1. skipped/paused/no order/`missed_delivery_window`/`address_not_found` → unchanged (frozen). `customer_unavailable`/`gate_locked`/`skipped_low_balance` → reset 0.
Milestones: 7 → badge; 30 → free curd added to next order (`source:'reward'`, 0 paise); 90 → ₹100 wallet credit. Created via `rewards/{uid}_{milestone}` `create()` so never twice.

## Flutter conventions
- Dart 3, Flutter stable. Packages: supabase_flutter, http, flutter_bloc, go_router, get_it, intl, uuid. Rider adds drift, drift_flutter, connectivity_plus, geolocator, image_picker, url_launcher. Customer adds razorpay_flutter, table_calendar.
- `packages/shared` (path dependency): models, `ist.dart`, `money.dart` (paise → "₹60.00"), `functions_client.dart` (wraps `functions.invoke`), theme, error mapping.
- Structure per app: `lib/features/<feature>/{data,cubit,ui}`, `lib/app/{router.dart,di.dart}`.
- Supabase URL and anon key come from `--dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=…` (or the defaults in `packages/shared/lib/supabase/config.dart`). There is no emulator: development uses the same free Supabase project (the schema is in `supabase/migrations`).
- Rider UI: dark theme, large touch targets (min 56 dp), one-handed bottom actions.

## Phone login (no SMS provider)
Supabase phone login needs a paid SMS provider, which we don't have. The customer and rider apps use the public Edge Function `phone-login` (number + demo OTP `123456`, secret `DEMO_OTP` overrides it). It maps each number to an Auth user with the derived email `p<91…>@phone.dairy.test` and returns a one-time token the app trades for a normal session (`verifyOTP`). Only the customer app may create accounts; riders are added by the admin. `registerCustomer` takes the phone from that account's email, never from the request. Demo-grade security: replace with a real SMS provider before real use.

## Test accounts (OTP 123456 for every number)
+91 90000 00001 active customer · +91 90000 00002 new customer · +91 90000 00011 rider A · +91 90000 00012 rider B · +91 90000 00003..06 spare signups. Admin: admin@dairy.test (email/password).

## Commands
- `cd backend && npm test` — jest unit tests + SQL/wallet tests on an in-memory Postgres (PGlite)
- `cd backend && npm run seed` — seed the Supabase project in `backend/.env.local` (service-role key; never committed)
- `npx supabase db push` — apply `supabase/migrations`; `npx supabase functions deploy api razorpay-webhook tick` — deploy
- `flutter build apk --release` in each mobile app; `flutter build web` in admin_panel; `firebase deploy --only hosting` for the admin panel

## Git
Commit after each working feature with a clear message (`feat(customer): skip tomorrow with cutoff`). Never one giant commit.
