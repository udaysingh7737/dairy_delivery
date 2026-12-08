/**
 * Called every 5 minutes by pg_cron (see supabase/schedule_tick.sql).
 * Not a user endpoint: it needs the shared TICK_SECRET in the x-tick-secret header.
 */
import { timingSafeEqual } from 'node:crypto';
import { Buffer } from 'node:buffer';
import { runTick } from '../_shared/jobs/tick.ts';
import { secrets } from '../_shared/secrets.ts';
import { sql } from '../_shared/services/db.ts';

Deno.serve(async (req) => {
  const given = Buffer.from(req.headers.get('x-tick-secret') ?? '');
  const wanted = Buffer.from(secrets.tickSecret());
  if (given.length !== wanted.length || !timingSafeEqual(given, wanted)) return new Response('forbidden', { status: 403 });
  try {
    return Response.json(await runTick(sql()));
  } catch (err) {
    console.error('tick failed', err);
    return Response.json({ error: String(err) }, { status: 500 });
  }
});
