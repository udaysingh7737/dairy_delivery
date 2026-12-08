-- Complaints (with photo) and returnable-bottle tracking. Both are "good to
-- have" additions on top of the original CLAUDE.md spec, kept to the same
-- rules as everything else: clients only read, Edge Functions write, money
-- movement (a complaint refund) goes through the same wallet ledger.

-- One complaint per order: id = orderId, matching getUploadSignature's
-- existing kind:'complaint' design (publicId = refId = orderId), so
-- re-raising on the same order overwrites the same photo instead of piling up.
create table public.complaints (
  id              text primary key references public.orders (id),
  uid             uuid not null references public.users (id),
  description     text not null check (char_length(description) <= 500),
  photo_url       text,
  status          text not null default 'open' check (status in ('open', 'resolved')),
  refund_paise    integer not null default 0,
  resolution_note text not null default '',
  resolved_by     uuid,
  created_at      timestamptz not null default now(),
  resolved_at     timestamptz
);
create index complaints_uid    on public.complaints (uid);
create index complaints_status on public.complaints (status);

grant select on public.complaints to authenticated;
alter table public.complaints enable row level security;
create policy complaints_read on public.complaints for select to authenticated
  using (public.app_role() = 'admin' or uid = auth.uid());

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.complaints;
  end if;
end $$;

-- Returnable bottles currently with the customer: += qty delivered that day
-- (products with returnable_bottle = true), -= what the rider collects back.
-- Read via the existing users_read policy (own row, or admin); no new grant.
alter table public.users add column bottles_out integer not null default 0;
