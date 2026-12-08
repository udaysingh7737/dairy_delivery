# Offline delivery test (rider app)

Goal: a rider marks 3 stops with **no network**, turns the network back on,
and every customer is charged **exactly once** in `wallet_txns`.

## How it works (one paragraph)

Each tap reads `dairy/clock` (elapsedRealtime + BOOT_COUNT) first, then writes a
`pending_events` row in SQLite (Drift) with a uuid `eventId` and the signed sync
anchor from shift start. GPS is attached afterwards. The UI updates straight away.
The sync engine runs on network change, app resume, every 30 s and after each tap.
It uploads any photo to Cloudinary (`public_id = eventId`), then calls
`submitDeliveryEvents` in batches. A row is marked done only when the server
answers `ok` or `duplicate`. On the server, `delivery_events.id = eventId` stores the
result and the charge uses `wallet_txns.id = {orderId}_charge`, a primary-key
insert inside a transaction. A re-sent event, or a second event for the same order, can
therefore never charge twice.

## Setup

There is no emulator: the apps use the free Supabase project (see the README).
Seed it once, with a release or debug build of the rider app installed:

```bash
cd backend && npm run seed       # needs backend/.env.local (service-role key + DB url)
```

The delivery window closes at 07:00 IST (`settings.lockout`). To test in the
evening, raise it temporarily in the admin panel (Settings) and put it back
afterwards. Or in the Supabase SQL Editor:

```sql
update settings set lockout = '23:59' where id = 'ops';   -- restore to '07:00' afterwards
```

Install the rider app:

```bash
cd apps/rider_app
flutter run --dart-define=SUPABASE_ANON_KEY=<publishable key>
```

## Steps

1. **Sign in** as rider A: `+91 90000 00011`. The demo OTP is `123456`.
2. The **Today's pickup** screen loads. It has fetched the route and the signed
   anchor and saved both on the phone. Tap **Start deliveries** and allow location.
3. Note the wallet balances of the first 3 customers on the route (Supabase Table Editor →
   `wallets`, rows for the first 3 customers, or the admin panel Customers page).
4. **Airplane mode on**. On the emulator:
   `adb shell cmd connectivity airplane-mode enable`. On a phone, use quick settings.
5. Mark stops 1–3 **Delivered**. On stop 1, also **Add photo**. Optionally mark
   stop 4 **Not delivered → Gate locked**.
   - Each card flips at once to *Delivered* with a cloud icon.
   - The strip shows **"N waiting to sync — saved on this phone"**.
   - The cloud icon in the app bar has a badge **N**. Tap it to open the sync queue,
     where each event says *Waiting to sync* / *No connection — will retry
     automatically* and the photo says *Photo on phone*.
6. *(Optional, harder)* Kill the app (swipe away or `adb shell am force-stop
   com.dairy.rider_app`) and open it again, still offline. It shows the route saved
   on the phone with an *Offline* banner, and the queue is still there.
7. **Airplane mode off**: `adb shell cmd connectivity airplane-mode disable`.
   Do nothing else. Within a few seconds (connectivity trigger, else the 30 s
   timer) the badge goes to *All synced* and the cards show the server status.

## Check the result

In the Supabase Table Editor (or the admin panel):

| Where | Expected |
|---|---|
| `orders` rows `{today}_<uid>` for the 3 customers | `status: delivered`; `proof` has lat/lng, `gpsTimeMs`, `estTimeMs` (jsonb); stop 1 also has `proof.photoUrl` (`…/dairy/proof/{eventId}.jpg`) |
| `orders` row for stop 4 | `status: not_delivered`, `reason: gate_locked` |
| `wallet_txns` `{orderId}_charge` (one per delivered order) | exactly **one** debit per delivered order; `balance_after` = old balance − order total |
| `wallet_txns` for stop 4 | **no** charge for today (not delivered = never charged) |
| `delivery_events` row per tap | one per tap, `result.status: ok`, `why: online_before_lockout` (sync happened before the window closed) |

## Duplicate prevention: re-send an already synced event

Take an `id` from `delivery_events` and send it again, twice in one batch,
as rider A (POST `/functions/v1/api/submitDeliveryEvents` with the rider JWT). Roughly:

```python
ev = {'eventId': '<same id>', 'orderId': '<today>_cust_active', 'action': 'delivered',
      'elapsedMs': 1000, 'bootCount': 1, 'anchor': <fresh getSyncAnchor result>}
submitDeliveryEvents({'events': [ev, ev]})   # POST api/submitDeliveryEvents
```

Both results come back as `status: duplicate` with the original stored result.
The balance and the `wallet_txns` count do not change.

## Lockout in the app

Set `lockout` to a time that has already passed (e.g. `"21:00"` in the evening),
kill and reopen the app (online) and open the route:

- A red banner reads *"Delivery window closed at 9:00 PM. Delivered can no longer be marked — call the hub."*
- In a stop sheet, **Delivered** is disabled with the same message. *Not delivered* still works.

The app judges this by `anchor.serverTimeMs + (elapsedRealtime − anchor.elapsedMs)`,
never by the phone clock, so changing the phone's time does nothing.

**Restore** `lockout` to `"07:00"` when done.

## Late or suspicious syncs (server rules, for reference)

If a sync arrives **after** lockout, the tap is still accepted (and a Delivered
overrides `missed_delivery_window` and charges) only when:

- it is the same boot as the anchor
- the estimated tap time is before lockout
- |GPS time − estimated time| ≤ 120 s
- the sync is within 6 h of the anchor

Otherwise the order goes to `needs_review` with no charge, and the rider sees
*"Under review"* in the sync queue with the reason (e.g. *Phone restarted before sync — sent to admin*).

## Automated tests

```bash
cd apps/rider_app && flutter test
```

- `test/sync_engine_test.dart`
  - queued twice → stored once, sent once
  - network failure keeps the row, and the next round re-sends the same eventId
  - server rejection is kept as rejected, not retried
  - overlapping rounds send once
  - an offline photo waits and then uploads
  - a photo refused 3× → the event is sent without it
- `test/server_clock_test.dart`: anchor-adjusted time, lockout boundary, reboot → unknown.
