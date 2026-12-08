-- The customer app's Wallet screen streams `offer_redemptions` (to work out the
-- live recharge-bonus preview), but that table was left out of the publication
-- in the first migration. Supabase Realtime then refuses the subscription and
-- the app reports "You are offline" even though everything else is fine.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.offer_redemptions;
  end if;
end $$;
