-- Poll the telemetry store's health and exit non-zero when something critical is firing.
--
-- This is the entry point Server/OPS_RUNBOOK.md section 4 describes: run it from cron, from CI,
-- from a monitor, or by hand. `raise exception` is what makes the exit status non-zero (psql
-- reports 3 with ON_ERROR_STOP on), so an alert can key on the process status instead of parsing
-- text - the notices are for the human reading the output.
--
-- It reads only counts and byte sizes, through public.check_telemetry_health() - which 015 locks
-- down to the service role - so run it as the service role or a privileged psql. The shipped
-- anon key cannot execute it.
--
-- Usage:
--   psql -v ON_ERROR_STOP=1 -d "$DB" -f Server/check_health.sql
--
-- For thresholds other than the defaults, call the function directly instead of editing this
-- file (see OPS_RUNBOOK.md section 4):
--   select * from public.check_telemetry_health(p_window_hours => 6);
--
-- The one argument this file does pass is the *traffic expectation*, from `-v expect_traffic`:
--
--   psql -v ON_ERROR_STOP=1 -v expect_traffic=false -d "$DB" -f Server/check_health.sql
--
-- Omitted, it is `true`, which is the launch-safe posture: no run in the window on a store that
-- has ever received one is a broken pipeline (023), and a store that never had traffic stays
-- quiet. `false` says this deployment has no players yet - `ingest_stalled` then reports `ok` and
-- names the last arrival, so a paused window is visible instead of silent, while every other
-- check keeps its severity. The expectation is a policy of the deployment, not a property of the
-- store, which is why it arrives here rather than as a column or a default: the verdict function
-- keeps the strict default, and a caller that forgets the flag is judged as a live game is.
-- `.github/workflows/health_check.yml` reads it from `EXPECT_LIVE_TRAFFIC` and probes the ingest
-- path itself with an empty batch, so turning the expectation off leaves the pipeline watched.
--
-- It always prints exactly one `telemetry-health-summary critical=N warning=M` line before it
-- exits - on the healthy path and on the failing one alike - so the workflow that polls it can
-- alert on a *warning* without re-parsing the human-oriented check lines, and a new check can be
-- added without the parser changing. A warning still exits 0: it is a signal to read
-- OPS_RUNBOOK.md, not a reason to page somebody at 3am.
--
-- This is deliberately NOT one of the CI gates. It reads a live deployment's data, and on an
-- empty database every check is legitimately quiet, so a green run would prove nothing.

\set ON_ERROR_STOP on

-- psql substitutes `:'expect_traffic'` into the SQL text but not inside a dollar-quoted body, so
-- the flag rides in a session setting the block below reads instead. `\gset` is what keeps the
-- call's one-row result out of the output the workflow greps.
\if :{?expect_traffic}
\else
\set expect_traffic true
\endif
select set_config('telemetry.expect_traffic', coalesce(nullif(:'expect_traffic', ''), 'true'), false) as applied \gset

do $$
declare
    r        record;
    critical int := 0;
    warned   int := 0;
    expect   boolean := coalesce(current_setting('telemetry.expect_traffic', true), 'true')::boolean;
begin
    for r in select * from public.check_telemetry_health(p_expect_traffic => expect) loop
        if r.severity = 'ok' then
            raise notice 'ok        %  %', rpad(r.check_name, 22), r.observed;
        else
            raise notice '% %  %', rpad(upper(r.severity), 9), rpad(r.check_name, 22), r.observed;
            raise notice '          threshold: %', r.threshold;
            raise notice '          next:      %', r.advice;
        end if;

        if r.severity = 'critical' then
            critical := critical + 1;
        elsif r.severity = 'warning' then
            warned := warned + 1;
        end if;
    end loop;

    -- One machine-readable line, emitted on both paths: a critical finding raises immediately
    -- below, so this has to come first or the alerting workflow never sees the counts it keys on.
    raise notice 'telemetry-health-summary critical=% warning=%', critical, warned;

    if critical > 0 then
        raise exception 'telemetry health: % critical check(s) firing - see Server/OPS_RUNBOOK.md', critical;
    end if;

    raise notice 'telemetry health: ok (% warning(s))', warned;
end $$;