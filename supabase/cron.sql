-- Runs the match collector every 3 minutes.
-- 1. Database > Extensions: enable pg_cron and pg_net.
-- 2. Replace YOUR-PROJECT-REF and YOUR-COLLECTOR-TOKEN (the same value as
--    the COLLECTOR_TOKEN secret), then run this in the SQL Editor.
-- To stop it:  select cron.unschedule('collect-matches');

select cron.schedule(
  'collect-matches',
  '*/3 * * * *',
  $$
  select net.http_post(
    url := 'https://YOUR-PROJECT-REF.supabase.co/functions/v1/collect-matches',
    headers := '{"Content-Type": "application/json", "x-collector-token": "YOUR-COLLECTOR-TOKEN"}'::jsonb,
    body := '{}'::jsonb,
    timeout_milliseconds := 120000
  );
  $$
);
