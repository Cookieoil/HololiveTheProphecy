-- Health checks for the telemetry store: the half 012 left to a human.
--
-- 012 built the four `v_ops_*` views, and Server/OPS_RUNBOOK.md section 3 is the playbook for
-- each thing that goes wrong. Both assume somebody decides when to look - which is the one part
-- of monitoring a runbook cannot do. And the failures this store actually has are *silent*: the
-- ingest stops, a client clock goes wrong, retention stops running. Every view keeps answering
-- happily and the first sign of trouble is a balance question answered wrongly.
--
-- This migration turns those numbers into explicit verdicts against named thresholds, so "is
-- anything wrong right now?" is one call with one answer, and Server/check_health.sql can poll
-- it from cron, CI or a monitor - it exits non-zero on a critical finding.
--
-- Every check returns a row whether or not it fires, so the healthy picture is visible too: a
-- check that only speaks when it is angry cannot be told apart from one that stopped running.
-- The thresholds are parameters with defaults, exactly like prune_telemetry_data's windows, so
-- an operator can tighten one call without a migration.
--
-- What the database deliberately CANNOT check, and where that signal lives instead: a client
-- whose `schema_version` outran the server has every event dropped by `rows.ts` before a row is
-- written, so it leaves no trace in a table. That one is the `dropped_*` counters on the
-- function's `stored` log line (Server/README.md) - the log can see it, the schema cannot.
--
-- Apply with: supabase db push   (or psql -f 015_ops_health_check.sql)


-- ---------------------------------------------------------------------------
-- The checks. One row per check:
--   check_name  a stable identifier, safe to key an alert or a dashboard on
--   severity    ok | warning | critical
--   observed    what the numbers are right now, in words
--   threshold   what would have to be true for this check to stay quiet
--   advice      where to go next (Server/OPS_RUNBOOK.md)
-- ---------------------------------------------------------------------------
create or replace function public.check_telemetry_health(
    p_window_hours     int     default 24,
    p_clock_skew_secs  int     default 86400,
    p_debug_share_pct  numeric default 25,
    p_storage_bytes    bigint  default 2147483648
)
returns table (
    check_name text,
    severity   text,
    observed   text,
    threshold  text,
    advice     text
)
language plpgsql
-- Runs with the caller's privileges, like 009/010/011/014: the operator (the service role, or a
-- privileged psql) already bypasses RLS, so INVOKER is enough and keeps this out of every
-- privilege-escalation path.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_hours    int := greatest(coalesce(p_window_hours, 24), 1);
    v_window   interval;
    v_now      timestamptz := now();
    v_recent   int := 0;
    v_previous int := 0;
    v_skewed   int := 0;
    v_debris   int := 0;
    v_bytes    bigint := 0;
    v_sched    text;
begin
    v_window := make_interval(hours => v_hours);

    -- 1. Is anything arriving at all? A quiet window after a busy one is the signature of a
    --    broken pipeline rather than of a game nobody played - and on a store that has never had
    --    traffic both windows are empty, so a fresh deploy does not page anyone.
    select count(*) into v_recent
      from telemetry_runs
     where received_at >= v_now - v_window;
    select count(*) into v_previous
      from telemetry_runs
     where received_at >= v_now - (v_window * 2)
       and received_at <  v_now - v_window;

    if v_recent = 0 and v_previous > 0 then
        return query select 'ingest_stalled', 'critical',
            format('0 run(s) in the last %s h; %s in the %s h before that',
                   v_hours, v_previous, v_hours),
            format('no run received in %s h while the window before it had some', v_hours),
            'the pipeline is down: check the function and gateway logs, then Server/OPS_RUNBOOK.md section 1';
    else
        return query select 'ingest_stalled', 'ok',
            format('%s run(s) in the last %s h (%s in the window before)',
                   v_recent, v_hours, v_previous),
            format('at least one run in %s h', v_hours),
            'none';
    end if;

    -- 2. Is the store still bounded? 011's prune only bounds it if something runs it, and 013's
    --    schedule needs pg_cron - which is exactly the step a deploy can silently miss.
    if exists (select 1 from pg_extension where extname = 'pg_cron') then
        select schedule into v_sched from cron.job where jobname = 'telemetry-retention';
        if v_sched is null then
            return query select 'retention_scheduled', 'critical',
                'pg_cron is installed but there is no telemetry-retention job',
                'a cron job named telemetry-retention',
                'the store is unbounded: run the cron.schedule snippet in Server/README.md (OPS_RUNBOOK.md section 1)';
        else
            return query select 'retention_scheduled', 'ok',
                format('telemetry-retention is scheduled (%s)', v_sched),
                'a cron job named telemetry-retention',
                'none';
        end if;
    else
        return query select 'retention_scheduled', 'ok',
            'pg_cron is not installed: the database does not schedule retention',
            'a cron job named telemetry-retention',
            'none (schedule the prune from outside the database if pg_cron is unavailable)';
    end if;

    -- 3. A client clock that is wrong skews every time-based reading, and it is the client's to
    --    get wrong. The 86400 default matches the window v_ops_ingest_daily calls skewed, so the
    --    view and this check agree unless an operator deliberately changes one of them.
    select count(*) into v_skewed
      from telemetry_runs
     where received_at >= v_now - v_window
       and started_at is not null
       and abs(extract(epoch from (received_at - started_at))) > p_clock_skew_secs;

    if v_skewed > 0 then
        return query select 'clock_skew', 'warning',
            format('%s of %s run(s) in the window are more than %s s off the server clock',
                   v_skewed, v_recent, p_clock_skew_secs),
            format('more than %s s between started_at and received_at', p_clock_skew_secs),
            'the client clock is wrong: see v_ops_ingest_daily.clock_skewed_runs';
    else
        return query select 'clock_skew', 'ok',
            format('no run in the window is more than %s s off the server clock', p_clock_skew_secs),
            format('more than %s s between started_at and received_at', p_clock_skew_secs),
            'none';
    end if;

    -- 4. A developer build reaching players means the build pipeline shipped the wrong binary,
    --    and it is the one way a run can be in the store yet never belong in a balance number.
    if v_recent > 0 then
        select count(*) into v_debris
          from telemetry_runs
         where received_at >= v_now - v_window
           and (is_debug_build or was_debug_tainted);

        if (v_debris::numeric * 100.0 / v_recent) > p_debug_share_pct then
            return query select 'debug_share', 'warning',
                format('%s of %s run(s) in the window are a developer build or tester-tainted (%s%%)',
                       v_debris, v_recent, round(v_debris::numeric * 100.0 / v_recent, 1)),
                format('more than %s%% of the window''s runs', p_debug_share_pct),
                'the build pipeline may have shipped a developer build: see v_ops_versions';
        else
            return query select 'debug_share', 'ok',
                format('%s of %s run(s) in the window are debug or tainted', v_debris, v_recent),
                format('more than %s%% of the window''s runs', p_debug_share_pct),
                'none';
        end if;
    else
        return query select 'debug_share', 'ok',
            'no runs in the window to judge',
            format('more than %s%% of the window''s runs', p_debug_share_pct),
            'none';
    end if;

    -- 5. The quota is the one limit that takes the endpoint down when it is hit, and it grows
    --    quietly - so the number the retention sweep is judged against is itself checked.
    select coalesce(sum(total_bytes), 0) into v_bytes from v_ops_storage_footprint;

    if v_bytes > p_storage_bytes then
        return query select 'storage_growth', 'warning',
            format('the telemetry relations hold %s bytes', v_bytes),
            format('more than %s bytes', p_storage_bytes),
            'run a dry-run prune and read the footprint: Server/OPS_RUNBOOK.md section 3b';
    else
        return query select 'storage_growth', 'ok',
            format('the telemetry relations hold %s bytes', v_bytes),
            format('more than %s bytes', p_storage_bytes),
            'none';
    end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Lock the function down.
--
-- Supabase grants EXECUTE on a new function to PUBLIC by default and publishes every public
-- function under /rest/v1/rpc/. This one reads no personal data - only counts and byte sizes -
-- but it does report the operational picture, so it is locked down the way 011/014 are rather
-- than left open for an anon-key holder to poll.
--
-- Guarded rather than unconditional, exactly like 008/009/010/011/014: the migration test
-- applies this chain to a plain PostgreSQL that has neither `anon` nor `authenticated` nor
-- `service_role`, and each step is a no-op where the role does not exist.
-- ---------------------------------------------------------------------------
revoke all on function public.check_telemetry_health(int, int, numeric, bigint) from public;

do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.check_telemetry_health(int, int, numeric, bigint) to service_role';
    end if;
end $$;
