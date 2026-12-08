-- Dairy Delivery: schema, row-level security and realtime.
--
-- Design (same rules as the Firestore version it replaces):
--   * Clients can only READ business data. Every business write (orders, wallets,
--     wallet_txns, offers, streaks, rewards, demand, settings ...) is done by Edge
--     Functions with the service-role key, which bypasses RLS.
--   * The single client write: a user editing their own name / address /
--     instructions (column-level grant below).
--   * Money is integer paise. Business dates are text 'YYYY-MM-DD' (IST), so they
--     compare lexically. Ids of money rows are deterministic primary keys: inserting
--     the same id twice fails, which is what makes every money movement idempotent.
--
-- Names follow CLAUDE.md "Database tables"; columns are snake_case. Columns that
-- are additions to that spec are marked "addition".

-- ---------------------------------------------------------------- helpers

-- Role comes from the JWT's app_metadata. Users cannot edit app_metadata (only the
-- service-role key can), so a client cannot promote itself.
create or replace function public.app_role() returns text
language sql stable as $$
  select coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '')
$$;

-- Today's IST date from the DATABASE clock, never the phone's.
create or replace function public.ist_today() returns text
language sql stable as $$
  select to_char(now() at time zone 'Asia/Kolkata', 'YYYY-MM-DD')
$$;

-- ---------------------------------------------------------------- tables

create table public.users (
  id            uuid primary key references auth.users (id) on delete cascade,
  role          text not null check (role in ('customer', 'rider', 'admin')),
  name          text not null default '' check (char_length(name) <= 80),
  phone         text,
  address       jsonb,                       -- {text, lat, lng}
  instructions  text not null default '' check (char_length(instructions) <= 300),
  route_id      text,
  stop_seq      integer,
  device_id     text,
  created_at    timestamptz not null default now()
);

create table public.products (
  id                text primary key default gen_random_uuid()::text,
  name              text not null,
  unit              text not null,
  price_paise       integer not null check (price_paise >= 0),
  active            boolean not null default true,
  returnable_bottle boolean not null default false,
  sort_order        integer not null default 0
);

create table public.routes (
  id        text primary key,
  name      text not null,
  rider_id  uuid references public.users (id),
  hub       text not null default 'Main hub'
);

create table public.subscriptions (
  id               text primary key default gen_random_uuid()::text,
  uid              uuid not null references public.users (id),
  product_id       text not null references public.products (id),
  qty              integer not null check (qty between 1 and 10),
  freq             jsonb not null,            -- {type: daily|alternate|weekdays, days: [1..7]}
  start_date       text not null,
  pauses           jsonb not null default '[]',      -- [{from, to}]
  skips            jsonb not null default '[]',      -- ['YYYY-MM-DD']
  qty_changes      jsonb not null default '[]',      -- [{qty, from}]
  status           text not null default 'active' check (status in ('active', 'cancelled')),
  end_date         text,                      -- addition: first day with no delivery, once cancelled
  intro_offer_id   text,                      -- addition: the intro_price offer this subscription got
  created_at       timestamptz not null default now(),
  cancelled_at     timestamptz                -- addition
);
create index subscriptions_uid on public.subscriptions (uid);
create index subscriptions_active on public.subscriptions (status);

-- One order per customer per day: id = '{date}_{uid}'. The rider route, the
-- demand sheet and the customer calendar are all queries on this table.
create table public.orders (
  id             text primary key,
  date           text not null,
  uid            uuid not null,
  customer_name  text not null default '',
  address        jsonb,
  instructions   text not null default '',
  route_id       text,
  rider_id       uuid,
  stop_seq       integer,
  items          jsonb not null default '[]',   -- [{productId,name,unit,qty,unitPaise,offerPaise,source}]
  total_paise    integer not null default 0,
  status         text not null check (status in
                   ('scheduled', 'skipped', 'paused', 'skipped_low_balance', 'delivered', 'not_delivered', 'needs_review')),
  reason         text check (reason in ('customer_unavailable', 'gate_locked', 'address_not_found', 'missed_delivery_window')),
  proof          jsonb,                         -- {photoUrl,lat,lng,gpsTimeMs,estTimeMs}
  review         jsonb,                         -- addition: what the rider reported when sent to needs_review
  locked         boolean not null default false,
  updated_at     timestamptz not null default now()
);
create index orders_route_day on public.orders (route_id, date, stop_seq);
create index orders_uid_day   on public.orders (uid, date);
create index orders_day_status on public.orders (date, status);
create index orders_rider_day on public.orders (rider_id, date);

create table public.wallets (
  uid           uuid primary key references public.users (id),
  balance_paise integer not null default 0,
  updated_at    timestamptz not null default now()
);

-- Append-only ledger. id is deterministic (see CLAUDE.md rule 4).
create table public.wallet_txns (
  id             text primary key,
  uid            uuid not null references public.users (id),
  type           text not null check (type in ('credit', 'debit')),
  kind           text not null check (kind in ('recharge', 'bonus', 'delivery', 'manual', 'reward', 'refund')),
  amount_paise   integer not null check (amount_paise >= 0),
  balance_after  integer not null,
  ref            text not null default '',
  note           text not null default '',
  created_at     timestamptz not null default now()
);
create index wallet_txns_uid_time on public.wallet_txns (uid, created_at desc);

create table public.payment_orders (
  id            text primary key,              -- Razorpay order id
  uid           uuid not null references public.users (id),
  amount_paise  integer not null,
  offer_id      text,
  bonus_paise   integer not null default 0,
  status        text not null default 'created' check (status in ('created', 'paid')),
  payment_id    text,                          -- addition
  created_at    timestamptz not null default now(),
  paid_at       timestamptz                    -- addition
);

create table public.offers (
  id                  text primary key default gen_random_uuid()::text,
  type                text not null check (type in ('recharge_bonus', 'intro_price')),
  title               text not null,
  params              jsonb not null,
  new_customers_only  boolean not null default false,
  start_date          text not null,
  end_date            text not null,
  per_customer_limit  integer not null default 0,
  active              boolean not null default true
);

create table public.offer_redemptions (
  id                    text primary key,      -- '{offerId}_{uid}'
  offer_id              text not null,
  uid                   uuid not null,
  count                 integer not null default 0,
  total_discount_paise  integer not null default 0,
  address_key           text,                  -- addition: abuse guard (one intro per household)
  device_id             text                   -- addition: abuse guard (one intro per phone)
);
create index offer_redemptions_uid on public.offer_redemptions (uid);
create index offer_redemptions_address on public.offer_redemptions (offer_id, address_key);
create index offer_redemptions_device on public.offer_redemptions (offer_id, device_id);

create table public.streaks (
  uid         uuid primary key references public.users (id),
  current     integer not null default 0,
  best        integer not null default 0,
  last_date   text,
  badges      jsonb not null default '[]',
  updated_at  timestamptz not null default now()
);

create table public.rewards (
  id          text primary key,                -- '{uid}_{milestone}': a reward can only be created once
  uid         uuid not null,                   -- addition: for RLS and queries
  milestone   integer not null,
  kind        text not null,
  order_id    text,                            -- addition: which order carries the free curd
  created_at  timestamptz not null default now()
);
create index rewards_uid on public.rewards (uid);

create table public.delivery_events (
  id            text primary key,              -- the rider's eventId
  order_id      text not null,
  rider_id      uuid not null,
  action        text not null,
  result        jsonb not null,
  processed_at  timestamptz not null default now()
);

create table public.demand (
  date       text primary key,
  items      jsonb not null default '{}',      -- {productId: {name, qty}}
  locked     boolean not null default false,
  locked_at  timestamptz
);

create table public.audit_logs (
  id         uuid primary key default gen_random_uuid(),
  actor_uid  uuid not null,
  action     text not null,
  target     text not null,
  reason     text not null default '',
  created_at timestamptz not null default now()
);
create index audit_logs_time on public.audit_logs (created_at desc);

-- settings/ops: one row, admin-editable.
create table public.settings (
  id               text primary key,
  cutoff           text not null default '20:00',
  lockout          text not null default '07:00',
  window_start     text not null default '05:00',
  low_balance_days integer not null default 2
);
insert into public.settings (id) values ('ops');

-- ---------------------------------------------------------------- access
-- Start from nothing, then give SELECT where the old Firestore rules allowed reads.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all functions in schema public from anon;

grant select on public.users, public.products, public.routes, public.subscriptions, public.orders,
  public.wallets, public.wallet_txns, public.payment_orders, public.offers, public.offer_redemptions,
  public.streaks, public.rewards, public.delivery_events, public.demand, public.audit_logs, public.settings
  to authenticated;

-- The one client write: own profile fields. Column-level, so role/route/stop/phone
-- cannot be touched even though the policy below lets the row through.
grant update (name, address, instructions) on public.users to authenticated;

alter table public.users             enable row level security;
alter table public.products          enable row level security;
alter table public.routes            enable row level security;
alter table public.subscriptions     enable row level security;
alter table public.orders            enable row level security;
alter table public.wallets           enable row level security;
alter table public.wallet_txns       enable row level security;
alter table public.payment_orders    enable row level security;
alter table public.offers            enable row level security;
alter table public.offer_redemptions enable row level security;
alter table public.streaks           enable row level security;
alter table public.rewards           enable row level security;
alter table public.delivery_events   enable row level security;
alter table public.demand            enable row level security;
alter table public.audit_logs        enable row level security;
alter table public.settings          enable row level security;

-- ---------------------------------------------------------------- policies

-- users: own row, or admin. Own profile update only (columns limited by the grant).
create policy users_read on public.users for select to authenticated
  using (id = auth.uid() or public.app_role() = 'admin');
create policy users_update_self on public.users for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- Catalogue, offers and ops settings: any signed-in user.
create policy products_read on public.products for select to authenticated using (true);
create policy offers_read   on public.offers   for select to authenticated using (true);
create policy settings_read on public.settings for select to authenticated using (true);

create policy routes_read on public.routes for select to authenticated
  using (public.app_role() = 'admin' or (public.app_role() = 'rider' and rider_id = auth.uid()));

-- Riders see only orders on their route, only today (IST, database clock).
create policy orders_read on public.orders for select to authenticated
  using (
    public.app_role() = 'admin'
    or uid = auth.uid()
    or (public.app_role() = 'rider' and rider_id = auth.uid() and date = public.ist_today())
  );

-- Owner-or-admin tables.
create policy subscriptions_read     on public.subscriptions     for select to authenticated using (public.app_role() = 'admin' or uid = auth.uid());
create policy wallet_txns_read       on public.wallet_txns       for select to authenticated using (public.app_role() = 'admin' or uid = auth.uid());
create policy payment_orders_read    on public.payment_orders    for select to authenticated using (public.app_role() = 'admin' or uid = auth.uid());
create policy offer_redemptions_read on public.offer_redemptions for select to authenticated using (public.app_role() = 'admin' or uid = auth.uid());
create policy rewards_read           on public.rewards           for select to authenticated using (public.app_role() = 'admin' or uid = auth.uid());
create policy wallets_read           on public.wallets           for select to authenticated using (public.app_role() = 'admin' or uid = auth.uid());
create policy streaks_read           on public.streaks           for select to authenticated using (public.app_role() = 'admin' or uid = auth.uid());

create policy delivery_events_read on public.delivery_events for select to authenticated
  using (public.app_role() = 'admin' or (public.app_role() = 'rider' and rider_id = auth.uid()));

create policy demand_read     on public.demand     for select to authenticated using (public.app_role() = 'admin');
create policy audit_logs_read on public.audit_logs for select to authenticated using (public.app_role() = 'admin');

-- ---------------------------------------------------------------- realtime
-- The apps listen to these (Realtime applies the policies above per user).
-- Skipped when the publication does not exist (plain Postgres in tests).
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table
      public.orders, public.wallets, public.wallet_txns, public.subscriptions, public.streaks,
      public.users, public.products, public.offers, public.settings, public.demand, public.routes,
      public.rewards, public.audit_logs;
  end if;
end $$;
