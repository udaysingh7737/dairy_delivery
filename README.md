# Dairy Delivery

A daily milk subscription business: deliveries 05:00–07:00 IST, three apps on one Supabase backend.

| App | What it is | Where |
|---|---|---|
| Customer app | Flutter, Android. Subscribe, skip/pause, wallet recharge, calendar, streaks | `apps/customer_app` |
| Rider app | Flutter, Android. Morning route, works **offline**, syncs later | `apps/rider_app` |
| Admin panel | Flutter Web on Firebase Hosting | `apps/admin_panel` |
| Backend | Supabase: Postgres + RLS (`supabase/migrations`), Edge Functions in TypeScript on Deno (`supabase/functions`) | `supabase/` |
| Shared code | Models, IST helpers, money formatting, API client, theme | `packages/shared` |
| Backend tooling | Jest tests (PGlite = in-memory Postgres) and the seed script | `backend/` |

Supabase project `svcpqhrlslqkvbjgaltv` (Mumbai, free plan). The only Firebase product used is **Firebase Hosting**
(free Spark plan, project `milk-dairy-ed3c5`) for the admin panel. Photos go to Cloudinary, not Supabase Storage.

The backend was first written for Firebase Cloud Functions, which need the paid Blaze plan, so it was moved to Supabase
(Edge Functions are free). The rules did not change; see `CLAUDE.md`.

## Architecture

```mermaid
flowchart LR
  subgraph Clients
    C[Customer app]
    R[Rider app<br/>Drift / SQLite queue]
    A[Admin panel<br/>Flutter Web]
  end

  subgraph Supabase["Supabase (ap-south-1)"]
    AUTH[Auth<br/>phone OTP + app_metadata.role]
    PG[(Postgres + RLS<br/>+ Realtime)]
    FN[Edge Functions<br/>api + razorpay-webhook + tick]
    CRON(["pg_cron every 5 min"])
  end

  RZP[Razorpay]
  CLD[Cloudinary]

  C -- "read own rows / live streams" --> PG
  R -- "read today's route" --> PG
  A -- "read everything" --> PG
  C & R & A -- "all writes: functions.invoke('api/...')" --> FN
  FN -- "transactions (service role)" --> PG
  C -- "checkout" --> RZP
  RZP -- "webhook (signed)" --> FN
  R & C -- "signed upload (signature from FN)" --> CLD
  C & R & A --> AUTH
  CRON -- "pg_net + secret header" --> FN
```

The rule that holds it together: **clients read Postgres, but never write business data.**
Orders, wallets, transactions, offers, streaks, rewards, demand and settings are written only by
Edge Functions with the service-role key (row-level security gives clients SELECT only). All business logic lives in
`supabase/functions/_shared/domain/*` as pure, unit-tested TypeScript with no database imports.

One source of truth, no copies: a rider's route is a query on `orders` (`route_id = X and date = today`),
demand is the sum of tomorrow's `scheduled` orders, and the customer calendar is that customer's orders.

### Money and the wallet

- Money is integer paise everywhere. Dates are IST `YYYY-MM-DD` strings, decided on the server.
- Every money movement is a row with a deterministic primary key inserted inside a transaction while the wallet row is
  locked (`SELECT … FOR UPDATE`), so a retry cannot pay twice: `{orderId}_charge`, `{razorpayPaymentId}_credit`,
  `{razorpayPaymentId}_bonus`, `reward_{uid}_{milestone}`.
- Not delivered means never charged.

### Offline rider sync (the interesting part)

1. At shift start the app calls `getSyncAnchor`. The server returns its own time, the rider id, the date, and an
   HMAC signature over them.
2. Every tap reads Android `elapsedRealtime` and the boot count through a MethodChannel, and writes a row to a
   local SQLite queue with a uuid `eventId`. The phone's wall clock is never used.
3. The sync loop (network change, app resume, every 30 s) uploads photos to Cloudinary, then calls
   `submitDeliveryEvents`. A row is marked done only when the server says `ok` or `duplicate`.
4. The server estimates the tap time as `anchor.serverTime + (elapsed − anchor.elapsed)`. Before the 07:00 lockout
   it accepts. After lockout it accepts only if the phone has not rebooted, the estimate is before lockout, the GPS
   time agrees within 120 s, and the sync is within 6 h of the anchor. Otherwise the order goes to
   `needs_review` and an admin decides. A repeated `eventId` returns the stored result, so nothing is charged twice.

Step-by-step test: [docs/offline-test.md](docs/offline-test.md).

## Setup

Prerequisites: Flutter stable (3.38+), Node 20+, Android SDK, a free Supabase project, a Firebase project for hosting.
The Supabase and Firebase CLIs run through `npx`.

### 1. Backend tests (no Supabase account needed)

```bash
cd backend
npm install
npm test            # domain unit tests + wallet / tick / seed / RLS tests on in-memory Postgres
```

### 2. Supabase dashboard (once)

- **Phone login needs no dashboard setup.** Supabase's own phone provider needs a paid SMS provider (Twilio), so the
  apps use the `phone-login` function instead (see "Phone login" below). Leave the Phone provider off.
- **Auth → Providers → Email:** enabled (the admin signs in with email + password).
- **Project settings → API:** copy the *publishable (anon)* key and the *service_role* key.
- **Project settings → Database:** copy the connection string (pooler, with the DB password).

### 3. Deploy

```bash
npx supabase login
npx supabase link --project-ref svcpqhrlslqkvbjgaltv
npx supabase db push                                     # schema + RLS

# secrets: copy supabase/.env.secrets.example to supabase/.env.secrets (gitignored), fill it in, then
npx supabase secrets set --env-file supabase/.env.secrets
npx supabase functions deploy api phone-login razorpay-webhook tick
```

Secrets: `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`, `CLOUDINARY_CLOUD_NAME`,
`CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`, `ANCHOR_HMAC_SECRET` (any long random string), `TICK_SECRET`
(any long random string). Optional: `DEMO_OTP` (default `123456`). The Flutter apps never see them.

Schedule the 5-minute job: open `supabase/schedule_tick.sql`, put the value of `TICK_SECRET` where it says
`PASTE_TICK_SECRET_HERE`, and run it once in the Supabase SQL Editor.

### 4. Seed

```bash
cd backend
# backend/.env.local (gitignored): SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, SUPABASE_DB_URL
npm run seed        # 20 customers, 2 riders, 6 products, offers, admin user. Safe to re-run.
```

### 5. Apps

```bash
KEY=<publishable key>
cd apps/customer_app && flutter run --dart-define=SUPABASE_ANON_KEY=$KEY
cd apps/rider_app    && flutter run --dart-define=SUPABASE_ANON_KEY=$KEY
cd apps/admin_panel  && flutter run -d chrome --dart-define=SUPABASE_ANON_KEY=$KEY
```

Release builds and hosting:

```bash
cd apps/customer_app && flutter build apk --release --dart-define=SUPABASE_ANON_KEY=$KEY
cd apps/rider_app    && flutter build apk --release --dart-define=SUPABASE_ANON_KEY=$KEY
cd apps/admin_panel  && flutter build web --dart-define=SUPABASE_ANON_KEY=$KEY
firebase deploy --only hosting          # from the repo root; project milk-dairy-ed3c5
```

The APKs are at `apps/customer_app/build/app/outputs/flutter-apk/app-release.apk` and
`apps/rider_app/build/app/outputs/flutter-apk/app-release.apk` (debug-signed).

Razorpay webhook: in the Razorpay dashboard add
`https://svcpqhrlslqkvbjgaltv.supabase.co/functions/v1/razorpay-webhook`, events `payment.captured` and `order.paid`,
and the same secret as `RAZORPAY_WEBHOOK_SECRET`.

Notes:

- To test deliveries in the evening, raise `lockout` in the admin Settings page and put it back to `07:00`.
- `tick` can be run by hand: `curl -X POST -H "x-tick-secret: $TICK_SECRET" https://svcpqhrlslqkvbjgaltv.supabase.co/functions/v1/tick`.

## Test logins

OTP for **every** phone number is **123456** (demo login, no SMS; see "Phone login" below).

| Role | Login | Notes |
|---|---|---|
| Customer (active) | +91 90000 00001 | Subscription, ₹1,400 wallet, 12-day streak |
| Customer (new) | +91 90000 00002 | No subscription: try the intro price and the recharge bonus |
| Rider A | +91 90000 00011 | Route A |
| Rider B | +91 90000 00012 | Route B |
| Spare signups | +91 90000 00003 … 06 | For registering new customers |
| Admin | admin@dairy.test / `Admin@123` | Email and password |

### Recharge (demo bypass)

Razorpay and Paytm checkout are both implemented end to end (order creation, checkout, signature
verification, the Razorpay webhook) — but neither has a live merchant account yet, so there is nothing
to actually charge a card or UPI ID against. Rather than block the recharge flow on that, picking either
gateway in the app currently skips the real checkout and credits the wallet directly through the same
server-side, idempotent path a real payment would use (`demoRecharge` → `creditRecharge`), including the
recharge bonus offer. Switch back to live payments by setting real keys (`RAZORPAY_KEY_ID` /
`RAZORPAY_KEY_SECRET`, or the Paytm equivalents) and `supabase secrets set DEMO_PAYMENTS=off`.

- Card: `4111 1111 1111 1111`, any future expiry, any CVV; OTP `1234` (or choose "Success" on the bank page).
- UPI: `success@razorpay` pays, `failure@razorpay` fails.
- Offer to try: recharge ₹2,000 or more once and get ₹100 bonus, credited as its own `bonus` transaction.

## Phone login (demo OTP, no SMS)

Supabase phone login needs a paid SMS provider, so the customer and rider apps sign in like this instead:
enter a mobile number, then the OTP `123456`. The public `phone-login` Edge Function checks the OTP and signs in an
Auth user whose email is derived from the number (`p919000000001@phone.dairy.test`); the app then holds a normal
Supabase session, so RLS and role checks work as usual.

- **Customer app:** any number works. A new number becomes a new customer (name + address screen); an existing number
  signs back in to its own account.
- **Rider app:** only numbers an admin added as riders can sign in.
- **This is a demo shortcut.** Everybody shares the same OTP, so anybody who knows a phone number can sign in as it. For real
  use, connect an SMS provider in Supabase Auth and delete the `phone-login` function.

## Assumptions

- Cutoff 20:00 IST: before it, tomorrow is editable; after it, changes apply from the day after. The API
  returns `effectiveFrom` and the app says so in words.
- A delivered order is always charged, even if the wallet has too little. The balance can go negative; the admin sees
  it. The tick job skips orders the wallet cannot cover at cutoff, so this should be rare.
- The streak is not recalculated if an admin later resolves a review. It was already evaluated at lockout as "frozen".
- Intro price applies to the first 7 delivered days of a customer's first subscription, one per normalised
  address and per device.
- The rider app targets Android only (it reads boot count and `elapsedRealtime` natively).
- The admin panel reads Postgres directly (RLS lets the `admin` role read everything) and writes only through the API.
- Release APKs use the debug signing key. A Play Store build would need its own keystore.
- Supabase free projects pause after a week of inactivity; the 5-minute `tick` job keeps this one active.

## Good to have, built anyway

The brief lists these as optional. All five are in:

- **Complaints with a photo.** Customer: a "Raise a complaint" action on a past delivered/not-delivered day (Calendar), with an
  optional photo (same signed-upload pattern as the rider's proof photo, just not offline-queued — a complaint isn't
  time-critical). Admin: a Complaints queue that resolves one with an optional refund straight to the wallet (same ledger,
  same idempotent-txn-id rule as every other credit).
- **Returnable-bottle tracking.** `users.bottles_out` goes up by what a delivery hands over and down by what the rider
  collects back (a stepper on the stop sheet, defaulting to "all of them"). Shown on the customer's Home and the admin's
  customer detail.
- **Rider-initiated stop reordering.** A rider can drag their own stops into a different order for today (`riderReorderStops`)
  without touching tomorrow's default order (`users.stop_seq`, which only admin changes).
- **Rider leaderboard.** Riders & routes → Leaderboard: on-time delivery rate and current/best streak per rider over the
  trailing 30 days, from the same orders table everything else reads (a one-time report, not a live view).
- **Monthly wallet statement.** The Wallet page groups the transaction list into monthly cards with a net total per month,
  instead of one long flat list.

## What was cut

- **Push notifications.** FCM needs a Firebase backend setup we are not using. The customer app shows a low-balance
  banner and delivery updates itself from live data.
- **iOS and customer web.** Not built.
- **Admin pagination and charts.** Lists load whole; the dashboard is counts only.
- **Order editing by admin.** The admin can adjust wallets, resolve reviews and move stops, but cannot edit an individual order.
- **Refunds through Razorpay.** Wallet adjustments are manual credits with a reason.
- **Automated UI tests.** There are unit tests for domain logic, wallet idempotency, RLS policies, the rider sync
  engine and the admin data helpers. Screens were checked by hand.

## Where AI tools were used

Claude Code (Anthropic) wrote the first version of most of this repo from `CLAUDE.md` and the `prompts/` files:
the scaffold, domain functions and their tests, API handlers, schema and RLS, seed, the three apps and this README. It also
ported the backend from Firebase to Supabase when Blaze billing was not possible. I reviewed the code and decided the
business rules (they are all in `CLAUDE.md`).

## Business questions: draft answers

> Drafts only — reword these in your own voice before submitting. Each is ≤150 words.

Note on payments: Razorpay and Paytm checkout are both implemented (order creation, signature verification,
the webhook), but we don't have a live merchant account for either yet. Rather than leave the recharge flow
unusable, picking a gateway today bypasses the real checkout and credits the wallet directly through the
same idempotent server path a real payment would use — see "Recharge (demo bypass)" above.

**1. A customer taps "skip tomorrow" at 8:05 PM, five minutes after the 8:00 PM cutoff. What should the app do, and why?**
Nothing changes for tomorrow. By 20:00 `firstEditableDate()` already moved to the day after tomorrow, so the skip applies there instead — the app shows "It's past 8:00 PM — tomorrow's order is locked. Your skip applies from Wed, 9 Dec." `changeSubscription` also snaps that date forward to the customer's next real delivery day (e.g. an alternate-day plan skipping onto an off day), so the stored skip always lines up with an actual scheduled order. Tomorrow's order was already materialized and is about to be treated as real demand for procurement; a change landing five minutes after cutoff would make the quantity the dairy packs tonight wrong by the time anyone reads it. This is enforced using server time, not the client's clock, so a customer can't get around it by setting their phone back to 19:59. The same cutoff value also governs add-ons, so both close at the same moment for the same reason.

**2. A rider marks a stop Not delivered. What should happen to the customer's wallet, the unsold milk, and the customer's notifications?**
The wallet is untouched — `not_delivered` never runs the charge transaction ("not delivered = never charged"), so there's nothing to refund because nothing was taken. Unsold milk: the rider already picked it up from the hub before attempting the stop, so the app can't un-pick it — a real gap, noted as an assumption; we track what should be delivered, not the physical return of unsold stock after a failed stop. Notifications: push was cut (needs the paid FCM/Blaze tier), so the customer sees it live instead — the order's home card and calendar switch to "Not delivered" with the reason as soon as the rider's event syncs. The streak either freezes (`address_not_found`, nobody's clear fault) or resets (`customer_unavailable`, `gate_locked`, the customer's own fault) — a deliberate distinction.

**3. A rider marks a stop Delivered while offline at 6:55 AM, and the phone syncs at 7:20 AM, after the 7:00 AM lockout. How does the system decide whether to accept it, without trusting the phone's clock blindly?**
We never trust the wall clock. At shift start `getSyncAnchor` returns `{serverTimeMs, riderId, date}` signed with a server HMAC, alongside the phone's `elapsedRealtime`/`bootCount` — elapsed time counts up from boot and can't be changed by the user. At the 6:55 tap we read `elapsedRealtime` again; the server estimates `est = anchor.serverTimeMs + (nowElapsed − anchorElapsed)`. Sync arrives at 7:20, after lockout, but the event is still accepted because: `bootCount` still matches the anchor's (no reboot since shift start), `est` (6:55) is before the 7:00 lockout, the GPS fix's own timestamp is within 120s of `est`, and the sync happened within 6 hours of the anchor. If any of those fail — a reboot, a stale GPS fix, or too much time since the anchor — it goes to `needs_review` with no charge, and an admin decides by hand.

**4. Beyond adding up subscriptions, how would you estimate tomorrow's demand more accurately? Think about new sign-ups, vacations and festivals.**
Demand is already fairly accurate by design: subscriptions, pauses, skips and add-ons all close at the same 20:00 cutoff, so by the time `demand/{tomorrow}` is written there's no further uncertainty from late sign-ups or last-minute changes — everything editable has already closed. The two real gaps are things no subscription record can predict. First, context the admin already has but the app doesn't use: a small per-product/day adjustment (e.g. "+10% — festival tomorrow") based on past history, which we didn't build but would be the next addition. Second, the morning itself: rider mis-picks or short deliveries are logistics error, not demand error, and the app doesn't try to model them. We'd rather keep the subscription-derived number honest and let the admin apply an explainable manual buffer than hide guesswork inside an automatic forecast.

**5. Milk spoils within hours. Which feature in your app does most to reduce wastage?**
The cutoff-and-lock mechanism. Tomorrow's exact quantity per product is known and frozen at 20:00 the night before — the dairy procures exactly what's ordered, not an estimate — and `skipped_low_balance` removes any order the wallet can't cover before that number is even written, so milk is never packed for someone who can't pay. Between those two, nothing is procured or delivered that isn't going to be paid for and wanted. Compared to any post-delivery recovery (discounts, buybacks), preventing the wrong quantity from ever leaving the hub is the only thing that actually stops spoiled milk.

**6. Which single metric would you put at the top of the admin home screen, and why?**
Delivered-before-7:00-AM % — the dashboard's lead card. Fresh milk between 5 and 7 AM is the entire promise of the business, so a drop there is the earliest and truest signal something is wrong — an understaffed route, a bad assignment, a sync failure — hours before it would show up in revenue or complaints. Wallet balances and recharge totals move slowly and lag by days; this metric moves the same morning and points straight at which route or rider needs attention.

**7. Which offer or game mechanic in your app will do most to keep customers subscribed, and how do you stop abuse, e.g. many new accounts?**
The streak (30 days → free curd, 90 days → ₹100 wallet credit) does more than a one-time bonus, because it rewards sustained daily delivery — the actual subscribed behavior — rather than a single recharge, and a bad day resets it, creating a real "don't break the chain" pull to stay subscribed rather than skip or cancel. Abuse: the comparable recharge bonus is capped per customer via a server-side `offer_redemptions` row keyed by `uid` (one redemption, period), and the new-customer intro price is additionally guarded by a normalized address and a device ID, not just a phone number — so opening three new phone numbers at the same flat, on the same phone, doesn't get three intro prices or three bonuses.

**8. What did you cut, and what would you build next with one more week?**
Cut: push notifications (needs the paid Blaze/FCM tier — the apps show the same information live instead), a live payment gateway (Razorpay/Paytm are both wired up but bypassed in demo mode for lack of a merchant account), iOS and customer web, admin charts/pagination/order-editing beyond wallet adjustments and review resolution, Razorpay-side refunds (manual wallet credit instead), referral codes/tiers/scratch cards, and automated widget/UI tests (unit, wallet-idempotency, RLS and sync-engine tests exist; screens were checked by hand). With one more week: point `RAZORPAY_KEY_ID`/`RAZORPAY_KEY_SECRET` at a real test account to turn the demo bypass off, and add a small real-time layer (a web-push service worker for the admin panel, a lightweight poll-based in-app alert for mobile) to close most of the notification gap without a paid plan.
