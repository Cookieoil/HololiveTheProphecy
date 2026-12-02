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
-- This is deliberately NOT one of the CI gates. It reads a live deployment's data, and on an
-- empty database every check is legitimately quiet, so a green run would prove nothing.

\set ON_ERROR_STOP on

do $$
declare
    r        record;
    critical int := 0;
    warned   int := 0;
begin
    for r in select * from public.check_telemetry_health() loop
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

    if critical > 0 then
        raise exception 'telemetry health: % critical check(s) firing - see Server/OPS_RUNBOOK.md', critical;
    end if;

    raise notice 'telemetry health: ok (% warning(s))', warned;
end $$;
