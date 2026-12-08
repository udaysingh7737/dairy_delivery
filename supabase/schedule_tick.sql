-- Run ONCE in the Supabase SQL Editor (Dashboard → SQL Editor) after deploying the `tick` function.
-- It makes the database call the tick function every 5 minutes (pg_cron + pg_net).
-- Replace the two placeholders; the secret must equal TICK_SECRET in supabase/.env.secrets.
--
-- Not a migration on purpose: it contains a secret, and it must not be committed with real values.

create extension if not exists pg_cron;
create extension if not exists pg_net;

select cron.schedule(
  'dairy-tick',
  '*/5 * * * *',
  $$
  select net.http_post(
    url     := 'https://svcpqhrlslqkvbjgaltv.supabase.co/functions/v1/tick',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-tick-secret', 'PASTE_TICK_SECRET_HERE'),
    body    := '{}'::jsonb,
    timeout_milliseconds := 55000
  );
  $$
);

-- To check it is running:   select * from cron.job_run_details order by start_time desc limit 5;
-- To stop it:               select cron.unschedule('dairy-tick');
