-- Runs the send-alerts Edge Function every 5 minutes (replaces the unreliable GitHub schedule).
create extension if not exists pg_cron;
create extension if not exists pg_net;
select cron.unschedule('send-alerts') where exists (select 1 from cron.job where jobname = 'send-alerts');
select cron.schedule('send-alerts', '*/5 * * * *', $$
  select net.http_post(
    url := 'https://bymaworjhoweznntzfng.supabase.co/functions/v1/send-alerts',
    headers := '{"Content-Type":"application/json"}'::jsonb,
    body := '{}'::jsonb,
    timeout_milliseconds := 20000)
$$);
